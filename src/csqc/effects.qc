// effects.qc
// The finished picture goes through one more shader (qdc/glsl/qdc_scene.glsl):
// shade in corners, wet floors and blood that mirror the room, and
// the colours of each place. It has to know where the camera is, and
// what sort of place this is; both are sent from here, once a frame.
//   qdc_fx      "Extra effects": 0 = none, 1 = all but the mirrors, 2 = all
//   qdc_edges   "Smooth edges": the picture is drawn larger and shrunk. 0 = not,
//               1 = one and a half times the size, 2 = twice, which costs the most

var float autocvar_qdc_fx = 2;
var float autocvar_qdc_edges = 0;

float fx_was, smooth_was;
vector fx_wet, fx_dark, fx_light;

void Effects_Init()
{
	registercvar("qdc_fx_eye", "0 0 0");
	registercvar("qdc_fx_look", "50 90 100");
	registercvar("qdc_fx_lens", "0.6 0.35 0");
	registercvar("qdc_fx_wet", "0 1 0");
	registercvar("qdc_fx_dark", "1 1 1");
	registercvar("qdc_fx_light", "1 1 1");
	fx_was = smooth_was = -1;
}

// How wet it is, and how the colours lean. The first number says where the puddles
// are: 0 = none, 0.77 = on 3 of every 100 steps, 0.7 = 10, 0.63 = 20. The second is blood.
void Effects_Place(float lv)
{
	fx_wet = '0 1 0';
	fx_dark = fx_light = '1 1 1';
	switch (lv)
	{
	case 1: fx_wet = '0.77 1 0'; fx_dark = '0.92 0.98 1.12'; fx_light = '1.05 1 0.94'; return;
	case 2: fx_wet = '0.7 1 0'; fx_dark = '0.88 0.99 1.14'; fx_light = '1.06 1.01 0.92'; return;
	case 3: fx_wet = '0 0.7 0'; fx_dark = '1.06 0.92 0.98'; fx_light = '1.06 0.98 0.92'; return;
	case 4: fx_wet = '0.7 1 0'; fx_dark = '0.96 1.03 0.94'; fx_light = '1.04 1.02 0.9'; return;
	case PLACE_BARROW: fx_wet = '0.79 1 0'; fx_dark = '0.95 0.98 1.06'; fx_light = '1.06 1 0.92'; return;
	case PLACE_CHAPEL: fx_wet = '0.63 1 0'; fx_dark = '0.86 1.03 1.08'; fx_light = '1 1.03 1'; return;
	case PLACE_PITS: fx_wet = '0 1 0'; fx_dark = '1.04 0.95 0.95'; fx_light = '1.07 0.99 0.9'; return;
	case PLACE_WOODS: fx_wet = '0 1 0'; fx_dark = '0.9 1.03 1.05'; fx_light = '1.02 1.02 0.95'; return;
	case PLACE_FAR: fx_wet = '0.66 1 0'; fx_dark = '0.86 1.03 1.08'; fx_light = '1 1.03 1.01'; return;
	case PLACE_FELL: fx_wet = '0 1 0'; fx_dark = '0.98 0.97 1.06'; fx_light = '1.06 1 0.92'; return;
	case PLACE_POST: fx_wet = '0.78 1 0'; fx_dark = '0.93 1.02 1'; fx_light = '1.03 1.03 0.92'; return;
	case PLACE_MEWS: fx_wet = '0 0.86 0'; fx_dark = '1.02 0.96 0.98'; fx_light = '1.08 1 0.88'; return;
	case PLACE_RIME: fx_wet = '0 1 0'; fx_dark = '0.86 0.97 1.16'; fx_light = '1.04 1.02 1'; return;
	case PLACE_COLD: fx_wet = '0.79 0.9 0'; fx_dark = '0.84 0.98 1.16'; fx_light = '1.05 1.01 0.98'; return;
	case PLACE_LARDER: fx_wet = '0 0.66 0'; fx_dark = '1.02 0.93 1.05'; fx_light = '1.08 0.98 0.94'; return;
	case PLACE_ASH: fx_wet = '0 1 0'; fx_dark = '1.05 0.96 0.92'; fx_light = '1.1 0.99 0.86'; return;
	case PLACE_UNDER: fx_wet = '0.68 0.8 0'; fx_dark = '0.9 1 0.98'; fx_light = '1.1 1 0.84'; return;
	case PLACE_HALLS: fx_wet = '0.79 0.9 0'; fx_dark = '0.98 0.96 1.04'; fx_light = '1.1 1 0.84'; return;
	case PLACE_ASK: fx_wet = '0.72 1 0'; fx_dark = '0.94 0.92 1.14'; fx_light = '1.1 1 0.88'; return;
	case PLACE_ROOST: fx_wet = '0 1 0'; fx_dark = '1.06 0.94 0.92'; fx_light = '1.12 0.98 0.82'; return;
	case PLACE_MINE: fx_wet = '0.8 0.94 0'; fx_dark = '0.96 0.96 1.08'; fx_light = '1.1 1 0.84'; return;
	case PLACE_PANS: fx_wet = '0.72 1 0'; fx_dark = '0.98 0.94 1.06'; fx_light = '1.08 1 0.94'; return;
	case PLACE_CLINTS: fx_wet = '0.72 1 0'; fx_dark = '0.92 1 1.08'; fx_light = '1.07 1.03 0.92'; return;
	case PLACE_GRIKE: fx_wet = '0.66 1 0'; fx_dark = '0.88 1 1.1'; fx_light = '1.06 1.01 0.93'; return;
	case PLACE_SALT: fx_wet = '0.66 0.9 0'; fx_dark = '1 0.92 1.04'; fx_light = '1.08 0.99 0.92'; return;
	case PLACE_TOWER: fx_wet = '0 1 0'; fx_dark = '0.92 0.96 1.12'; fx_light = '1.09 1 0.88'; return;
	case PLACE_SLIP: fx_wet = '0 1 0'; fx_dark = '0.92 0.98 1.12'; fx_light = '1.05 1 0.94'; return;
	case PLACE_MARROW: fx_wet = '0.76 1 0'; fx_dark = '0.93 0.98 1.1'; fx_light = '1.03 1.01 0.96'; return;
	}
	// the village, which is dry
	fx_dark = '0.92 0.96 1.12';
	fx_light = '1.07 1.01 0.9';
}

// After the camera is in place, before the scene is drawn
void Effects_Frame()
{
	if (autocvar_qdc_fx != fx_was)
	{
		fx_was = autocvar_qdc_fx;
		cvar_set("r_postprocshader", fx_was ? "qdc_scene" : "");
	}
	if (autocvar_qdc_edges != smooth_was)
	{
		smooth_was = autocvar_qdc_edges;
		cvar_set("r_fxaa", "0");               // it makes the stone crawl as you walk
		cvar_set("r_renderscale", (smooth_was > 1) ? "2" : (smooth_was ? "1.5" : "1"));
	}
	if (!fx_was)
		return;
	vector eye = getproperty(VF_ORIGIN), ang = getproperty(VF_ANGLES);
	cvar_set("qdc_fx_eye", sprintf("%.3f %.3f %.3f", eye_x, eye_y, eye_z));
	cvar_set("qdc_fx_look", sprintf("%.4f %.4f %g", ang_x, ang_y, cam_first ? 3 : 100));
	cvar_set("qdc_fx_lens", sprintf("%.5f %.5f %.2f", cam_lens_x, cam_lens_y, cam_focus_z - 24));
	Effects_Place(getstatf(STAT_QDC_LEVEL));
	cvar_set("qdc_fx_wet", sprintf("%g %g %g", fx_wet_x, fx_wet_y, fx_wet_z));
	cvar_set("qdc_fx_dark", sprintf("%g %g %g", fx_dark_x, fx_dark_y, fx_dark_z));
	cvar_set("qdc_fx_light", sprintf("%g %g %g", fx_light_x, fx_light_y, fx_light_z));
}
