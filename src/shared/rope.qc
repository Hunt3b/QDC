// rope.qc
// A rope to swing on, as both sides see it: a pendulum that goes south and north. What it
// does is worked out from the clock, so nobody has to be told where it is, only when
// somebody has taken hold of it or let go.

#define ROPE_IDLE 0.52             // how far it goes by itself, in radians: there is a draught
#define ROPE_RIDE 0.98             // and with somebody on it, who means it
#define ROPE_WAX 1.5               // how soon
#define ROPE_RIDERS 4

.float rp_len, rp_phase;           // how long it is; where in its swing it was when the clock began
.float rp_was, rp_to, rp_at;       // how far it went, how far it is going to go, and since when

float Rope_Rate(entity r) { return sqrt(800 / r.rp_len); }
float Rope_Reach(entity r, float t) { return r.rp_to + (r.rp_was - r.rp_to) * pow(2.718, -ROPE_WAX * max(0, t - r.rp_at)); }

vector Rope_End(entity r, float t)
{
	float a = Rope_Reach(r, t) * sin(t * Rope_Rate(r) + r.rp_phase);
	return r.origin + [0, sin(a) * r.rp_len, -cos(a) * r.rp_len];
}

#define ROPE_SLIP 0.22             // and this is how long it takes to slide down to the knot

// Where somebody hangs who has hold of it
#define ROPE_HANDS '0 0 26'
