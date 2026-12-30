// songs.qc
// What the Prince of Mirkwood sings, one after another. The server keeps the time
// (ssqc/prince.qc) and every hero's own game plays it (csqc/bard.qc).
// tools/make_prince.py makes them, and prints how long they are.

#define BARD_SONGS 3

string Bard_File(float n)
{
	switch (n)
	{
	case 1: return "qdc/prince2.ogg";      // Make Way
	case 2: return "qdc/prince3.ogg";      // Not the Prince of Mirkwood
	}
	return "qdc/prince.ogg";               // The Brave Prince of Mirkwood
}

float Bard_Long(float n)
{
	switch (n)
	{
	case 1: return 106.5;
	case 2: return 108.9;
	}
	return 111.2;
}
