// songs.qc
// What the Prince of Mirkwood sings, one after another. The server keeps the time
// (ssqc/prince.qc) and every hero's own game plays it (csqc/bard.qc).
// tools/make_prince.py makes them, and prints how long they are.

#define BARD_SONGS 2

string Bard_File(float n)
{
	return (n == 1) ? "qdc/prince2.ogg" : "qdc/prince.ogg";      // Make Way; The Brave Prince of Mirkwood
}

float Bard_Long(float n)
{
	return (n == 1) ? 106.5 : 111.2;
}
