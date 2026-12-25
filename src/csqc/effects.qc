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
float fx_heat;
vector fx_wet, fx_dark, fx_light;

void Effects_Init()
{
	registercvar("qdc_fx_eye", "0 0 0");
	registercvar("qdc_fx_look", "50 90 100");
	registercvar("qdc_fx_lens", "0.6 0.35 0");
	registercvar("qdc_fx_wet", "0 1 0");
	registercvar("qdc_fx_heat", "0");
	registercvar("qdc_fx_dark", "1 1 1");
	registercvar("qdc_fx_light", "1 1 1");
	fx_was = smooth_was = -1;
}

// How wet it is (puddles, blood, how much drips), and how the colours lean
void Effects_Place(float lv)
{
	fx_wet = '0 1 0';
	fx_heat = 0;
	fx_dark = fx_light = '1 1 1';
	switch (lv)
	{
	case 1: fx_wet = '0.3 1 0.1'; fx_dark = '0.92 0.98 1.12'; fx_light = '1.05 1 0.94'; return;
	case 2: fx_wet = '0.62 1 0.3'; fx_dark = '0.88 0.99 1.14'; fx_light = '1.06 1.01 0.92'; return;
	case 3: fx_wet = '0.3 0.8 0.12'; fx_dark = '1.06 0.92 0.98'; fx_light = '1.06 0.98 0.92'; fx_heat = 1; return;
	case 4: fx_wet = '0.72 1 0.3'; fx_dark = '0.96 1.03 0.94'; fx_light = '1.04 1.02 0.9'; return;
	case PLACE_BARROW: fx_wet = '0.2 1 0.05'; fx_dark = '0.95 0.98 1.06'; fx_light = '1.06 1 0.92'; return;
	case PLACE_CHAPEL: fx_wet = '0.85 1 0.35'; fx_dark = '0.86 1.03 1.08'; fx_light = '1 1.03 1'; return;
	case PLACE_PITS: fx_wet = '0.12 1 0'; fx_dark = '1.04 0.95 0.95'; fx_light = '1.07 0.99 0.9'; fx_heat = 1; return;
	case PLACE_WOODS: fx_wet = '0.2 1 0.05'; fx_dark = '0.9 1.03 1.05'; fx_light = '1.02 1.02 0.95'; return;
	case PLACE_FAR: fx_wet = '0.6 1 0.05'; fx_dark = '0.86 1.03 1.08'; fx_light = '1 1.03 1.01'; return;
	case PLACE_MARROW: fx_wet = '0.4 1 0.1'; fx_dark = '0.93 0.98 1.1'; fx_light = '1.03 1.01 0.96'; return;
	}
	fx_wet = '0.12 1 0';                       // the village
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
	// How wide and high the view is: where the corner of the screen points
	vector to = unproject([screen_size_x, 0, 0.9]) - eye;
	makevectors(ang);
	float far = v_forward * to;
	cvar_set("qdc_fx_eye", sprintf("%.3f %.3f %.3f", eye_x, eye_y, eye_z));
	cvar_set("qdc_fx_look", sprintf("%.4f %.4f %g", ang_x, ang_y, cam_first ? 3 : 100));
	cvar_set("qdc_fx_lens", sprintf("%.5f %.5f %.2f", fabs(v_right * to) / far, fabs(v_up * to) / far, cam_focus_z - 24));
	Effects_Place(getstatf(STAT_QDC_LEVEL));
	cvar_set("qdc_fx_wet", sprintf("%g %g %g", fx_wet_x, fx_wet_y, fx_wet_z));
	cvar_set("qdc_fx_heat", ftos(fx_heat));
	cvar_set("qdc_fx_dark", sprintf("%g %g %g", fx_dark_x, fx_dark_y, fx_dark_z));
	cvar_set("qdc_fx_light", sprintf("%g %g %g", fx_light_x, fx_light_y, fx_light_z));
}
