// Made by tools/sharpen_textures.py: finer walls and floors while qdc_sharp is on.
// (sharp/none.tga is not there, on purpose: that takes the depth away again.)

ash_field
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/ash_field.tga
		normalmap sharp/ash_field_norm.tga
	else
		diffusemap sharp/old/ash_field.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

ash_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/ash_floor.tga
		normalmap sharp/ash_floor_norm.tga
	else
		diffusemap sharp/old/ash_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

ash_glass
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/ash_glass.tga
		normalmap sharp/ash_glass_norm.tga
	else
		diffusemap sharp/old/ash_glass.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

ash_grass
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/ash_grass.tga
		normalmap sharp/ash_grass_norm.tga
	else
		diffusemap sharp/old/ash_grass.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

ash_road
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/ash_road.tga
		normalmap sharp/ash_road_norm.tga
	else
		diffusemap sharp/old/ash_road.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

bar_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/bar_crack.tga
		normalmap sharp/bar_crack_norm.tga
	else
		diffusemap sharp/old/bar_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

bar_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/bar_floor.tga
		normalmap sharp/bar_floor_norm.tga
	else
		diffusemap sharp/old/bar_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

bar_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/bar_wall.tga
		normalmap sharp/bar_wall_norm.tga
	else
		diffusemap sharp/old/bar_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

bar_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/bar_wall2.tga
		normalmap sharp/bar_wall2_norm.tga
	else
		diffusemap sharp/old/bar_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

cav_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/cav_crack.tga
		normalmap sharp/cav_crack_norm.tga
	else
		diffusemap sharp/old/cav_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

cav_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/cav_floor.tga
		normalmap sharp/cav_floor_norm.tga
	else
		diffusemap sharp/old/cav_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

cav_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/cav_wall.tga
		normalmap sharp/cav_wall_norm.tga
	else
		diffusemap sharp/old/cav_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

clt_bank
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/clt_bank.tga
		normalmap sharp/clt_bank_norm.tga
	else
		diffusemap sharp/old/clt_bank.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

clt_grass
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/clt_grass.tga
		normalmap sharp/clt_grass_norm.tga
	else
		diffusemap sharp/old/clt_grass.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

clt_gravel
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/clt_gravel.tga
		normalmap sharp/clt_gravel_norm.tga
	else
		diffusemap sharp/old/clt_gravel.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

clt_meadow
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/clt_meadow.tga
		normalmap sharp/clt_meadow_norm.tga
	else
		diffusemap sharp/old/clt_meadow.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

clt_path
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/clt_path.tga
		normalmap sharp/clt_path_norm.tga
	else
		diffusemap sharp/old/clt_path.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

clt_rock
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/clt_rock.tga
		normalmap sharp/clt_rock_norm.tga
	else
		diffusemap sharp/old/clt_rock.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

clt_rope
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/clt_rope.tga
		normalmap sharp/clt_rope_norm.tga
	else
		diffusemap sharp/old/clt_rope.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

clt_slab
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/clt_slab.tga
		normalmap sharp/clt_slab_norm.tga
	else
		diffusemap sharp/old/clt_slab.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

clt_turf
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/clt_turf.tga
		normalmap sharp/clt_turf_norm.tga
	else
		diffusemap sharp/old/clt_turf.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

crate_a
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/crate_a.tga
		normalmap sharp/crate_a_norm.tga
	else
		diffusemap sharp/old/crate_a.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

crate_b
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/crate_b.tga
		normalmap sharp/crate_b_norm.tga
	else
		diffusemap sharp/old/crate_b.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

crate_c
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/crate_c.tga
		normalmap sharp/crate_c_norm.tga
	else
		diffusemap sharp/old/crate_c.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

dun_books
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/dun_books.tga
		normalmap sharp/dun_books_norm.tga
	else
		diffusemap sharp/old/dun_books.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

dun_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/dun_crack.tga
		normalmap sharp/dun_crack_norm.tga
	else
		diffusemap sharp/old/dun_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

dun_door
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/dun_door.tga
		normalmap sharp/dun_door_norm.tga
	else
		diffusemap sharp/old/dun_door.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

dun_doorx
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/dun_doorx.tga
		normalmap sharp/dun_doorx_norm.tga
	else
		diffusemap sharp/old/dun_doorx.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

dun_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/dun_floor.tga
		normalmap sharp/dun_floor_norm.tga
	else
		diffusemap sharp/old/dun_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

dun_floor2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/dun_floor2.tga
		normalmap sharp/dun_floor2_norm.tga
	else
		diffusemap sharp/old/dun_floor2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

dun_pillar
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/dun_pillar.tga
		normalmap sharp/dun_pillar_norm.tga
	else
		diffusemap sharp/old/dun_pillar.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

dun_trim
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/dun_trim.tga
		normalmap sharp/dun_trim_norm.tga
	else
		diffusemap sharp/old/dun_trim.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

dun_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/dun_wall.tga
		normalmap sharp/dun_wall_norm.tga
	else
		diffusemap sharp/old/dun_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

dun_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/dun_wall2.tga
		normalmap sharp/dun_wall2_norm.tga
	else
		diffusemap sharp/old/dun_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

far_mud
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/far_mud.tga
		normalmap sharp/far_mud_norm.tga
	else
		diffusemap sharp/old/far_mud.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

far_rock
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/far_rock.tga
		normalmap sharp/far_rock_norm.tga
	else
		diffusemap sharp/old/far_rock.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

far_rock2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/far_rock2.tga
		normalmap sharp/far_rock2_norm.tga
	else
		diffusemap sharp/old/far_rock2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

far_sand
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/far_sand.tga
		normalmap sharp/far_sand_norm.tga
	else
		diffusemap sharp/old/far_sand.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

far_sand2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/far_sand2.tga
		normalmap sharp/far_sand2_norm.tga
	else
		diffusemap sharp/old/far_sand2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fel_bank
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fel_bank.tga
		normalmap sharp/fel_bank_norm.tga
	else
		diffusemap sharp/old/fel_bank.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fel_grass
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fel_grass.tga
		normalmap sharp/fel_grass_norm.tga
	else
		diffusemap sharp/old/fel_grass.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fel_heath
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fel_heath.tga
		normalmap sharp/fel_heath_norm.tga
	else
		diffusemap sharp/old/fel_heath.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fel_peat
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fel_peat.tga
		normalmap sharp/fel_peat_norm.tga
	else
		diffusemap sharp/old/fel_peat.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fel_rock
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fel_rock.tga
		normalmap sharp/fel_rock_norm.tga
	else
		diffusemap sharp/old/fel_rock.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fle_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fle_crack.tga
		normalmap sharp/fle_crack_norm.tga
	else
		diffusemap sharp/old/fle_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fle_door
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fle_door.tga
		normalmap sharp/fle_door_norm.tga
	else
		diffusemap sharp/old/fle_door.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fle_doorx
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fle_doorx.tga
		normalmap sharp/fle_doorx_norm.tga
	else
		diffusemap sharp/old/fle_doorx.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fle_eye
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fle_eye.tga
		normalmap sharp/fle_eye_norm.tga
	else
		diffusemap sharp/old/fle_eye.tga
		normalmap sharp/none.tga
	endif
	fullbrightmap sharp/old/fle_eye_glow.tga
	program defaultwall
	{
		map $diffuse
	}
}

fle_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fle_floor.tga
		normalmap sharp/fle_floor_norm.tga
	else
		diffusemap sharp/old/fle_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fle_floor2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fle_floor2.tga
		normalmap sharp/fle_floor2_norm.tga
	else
		diffusemap sharp/old/fle_floor2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fle_gut
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fle_gut.tga
		normalmap sharp/fle_gut_norm.tga
	else
		diffusemap sharp/old/fle_gut.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fle_pillar
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fle_pillar.tga
		normalmap sharp/fle_pillar_norm.tga
	else
		diffusemap sharp/old/fle_pillar.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fle_trim
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fle_trim.tga
		normalmap sharp/fle_trim_norm.tga
	else
		diffusemap sharp/old/fle_trim.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fle_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fle_wall.tga
		normalmap sharp/fle_wall_norm.tga
	else
		diffusemap sharp/old/fle_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

fle_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/fle_wall2.tga
		normalmap sharp/fle_wall2_norm.tga
	else
		diffusemap sharp/old/fle_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

grk_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/grk_crack.tga
		normalmap sharp/grk_crack_norm.tga
	else
		diffusemap sharp/old/grk_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

grk_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/grk_floor.tga
		normalmap sharp/grk_floor_norm.tga
	else
		diffusemap sharp/old/grk_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

grk_top
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/grk_top.tga
		normalmap sharp/grk_top_norm.tga
	else
		diffusemap sharp/old/grk_top.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

grk_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/grk_wall.tga
		normalmap sharp/grk_wall_norm.tga
	else
		diffusemap sharp/old/grk_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

grk_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/grk_wall2.tga
		normalmap sharp/grk_wall2_norm.tga
	else
		diffusemap sharp/old/grk_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

gro_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/gro_crack.tga
		normalmap sharp/gro_crack_norm.tga
	else
		diffusemap sharp/old/gro_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

gro_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/gro_floor.tga
		normalmap sharp/gro_floor_norm.tga
	else
		diffusemap sharp/old/gro_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

gro_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/gro_wall.tga
		normalmap sharp/gro_wall_norm.tga
	else
		diffusemap sharp/old/gro_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

gro_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/gro_wall2.tga
		normalmap sharp/gro_wall2_norm.tga
	else
		diffusemap sharp/old/gro_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

ice_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/ice_crack.tga
		normalmap sharp/ice_crack_norm.tga
	else
		diffusemap sharp/old/ice_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

ice_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/ice_floor.tga
		normalmap sharp/ice_floor_norm.tga
	else
		diffusemap sharp/old/ice_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

ice_floor2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/ice_floor2.tga
		normalmap sharp/ice_floor2_norm.tga
	else
		diffusemap sharp/old/ice_floor2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

ice_red
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/ice_red.tga
		normalmap sharp/ice_red_norm.tga
	else
		diffusemap sharp/old/ice_red.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

ice_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/ice_wall.tga
		normalmap sharp/ice_wall_norm.tga
	else
		diffusemap sharp/old/ice_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

ice_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/ice_wall2.tga
		normalmap sharp/ice_wall2_norm.tga
	else
		diffusemap sharp/old/ice_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

kep_carpet
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/kep_carpet.tga
		normalmap sharp/kep_carpet_norm.tga
	else
		diffusemap sharp/old/kep_carpet.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

kep_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/kep_crack.tga
		normalmap sharp/kep_crack_norm.tga
	else
		diffusemap sharp/old/kep_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

kep_door
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/kep_door.tga
		normalmap sharp/kep_door_norm.tga
	else
		diffusemap sharp/old/kep_door.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

kep_doorx
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/kep_doorx.tga
		normalmap sharp/kep_doorx_norm.tga
	else
		diffusemap sharp/old/kep_doorx.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

kep_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/kep_floor.tga
		normalmap sharp/kep_floor_norm.tga
	else
		diffusemap sharp/old/kep_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

kep_floor2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/kep_floor2.tga
		normalmap sharp/kep_floor2_norm.tga
	else
		diffusemap sharp/old/kep_floor2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

kep_glass
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/kep_glass.tga
		normalmap sharp/kep_glass_norm.tga
	else
		diffusemap sharp/old/kep_glass.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

kep_pillar
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/kep_pillar.tga
		normalmap sharp/kep_pillar_norm.tga
	else
		diffusemap sharp/old/kep_pillar.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

kep_trim
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/kep_trim.tga
		normalmap sharp/kep_trim_norm.tga
	else
		diffusemap sharp/old/kep_trim.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

kep_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/kep_wall.tga
		normalmap sharp/kep_wall_norm.tga
	else
		diffusemap sharp/old/kep_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

kep_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/kep_wall2.tga
		normalmap sharp/kep_wall2_norm.tga
	else
		diffusemap sharp/old/kep_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

mar_board
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/mar_board.tga
		normalmap sharp/mar_board_norm.tga
	else
		diffusemap sharp/old/mar_board.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

mar_plank
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/mar_plank.tga
		normalmap sharp/mar_plank_norm.tga
	else
		diffusemap sharp/old/mar_plank.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

mar_shingle
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/mar_shingle.tga
		normalmap sharp/mar_shingle_norm.tga
	else
		diffusemap sharp/old/mar_shingle.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

mew_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/mew_crack.tga
		normalmap sharp/mew_crack_norm.tga
	else
		diffusemap sharp/old/mew_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

mew_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/mew_floor.tga
		normalmap sharp/mew_floor_norm.tga
	else
		diffusemap sharp/old/mew_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

mew_floor2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/mew_floor2.tga
		normalmap sharp/mew_floor2_norm.tga
	else
		diffusemap sharp/old/mew_floor2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

mew_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/mew_wall.tga
		normalmap sharp/mew_wall_norm.tga
	else
		diffusemap sharp/old/mew_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

mew_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/mew_wall2.tga
		normalmap sharp/mew_wall2_norm.tga
	else
		diffusemap sharp/old/mew_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

min_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/min_crack.tga
		normalmap sharp/min_crack_norm.tga
	else
		diffusemap sharp/old/min_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

min_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/min_floor.tga
		normalmap sharp/min_floor_norm.tga
	else
		diffusemap sharp/old/min_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

min_floor2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/min_floor2.tga
		normalmap sharp/min_floor2_norm.tga
	else
		diffusemap sharp/old/min_floor2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

min_trim
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/min_trim.tga
		normalmap sharp/min_trim_norm.tga
	else
		diffusemap sharp/old/min_trim.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

min_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/min_wall.tga
		normalmap sharp/min_wall_norm.tga
	else
		diffusemap sharp/old/min_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

min_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/min_wall2.tga
		normalmap sharp/min_wall2_norm.tga
	else
		diffusemap sharp/old/min_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

pit_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pit_crack.tga
		normalmap sharp/pit_crack_norm.tga
	else
		diffusemap sharp/old/pit_crack.tga
		normalmap sharp/none.tga
	endif
	fullbrightmap sharp/old/pit_crack_glow.tga
	program defaultwall
	{
		map $diffuse
	}
}

pit_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pit_floor.tga
		normalmap sharp/pit_floor_norm.tga
	else
		diffusemap sharp/old/pit_floor.tga
		normalmap sharp/none.tga
	endif
	fullbrightmap sharp/old/pit_floor_glow.tga
	program defaultwall
	{
		map $diffuse
	}
}

pit_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pit_wall.tga
		normalmap sharp/pit_wall_norm.tga
	else
		diffusemap sharp/old/pit_wall.tga
		normalmap sharp/none.tga
	endif
	fullbrightmap sharp/old/pit_wall_glow.tga
	program defaultwall
	{
		map $diffuse
	}
}

pit_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pit_wall2.tga
		normalmap sharp/pit_wall2_norm.tga
	else
		diffusemap sharp/old/pit_wall2.tga
		normalmap sharp/none.tga
	endif
	fullbrightmap sharp/old/pit_wall2_glow.tga
	program defaultwall
	{
		map $diffuse
	}
}

pri_cloth
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pri_cloth.tga
		normalmap sharp/pri_cloth_norm.tga
	else
		diffusemap sharp/old/pri_cloth.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

pri_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pri_floor.tga
		normalmap sharp/pri_floor_norm.tga
	else
		diffusemap sharp/old/pri_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

pri_glass
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pri_glass.tga
		normalmap sharp/pri_glass_norm.tga
	else
		diffusemap sharp/old/pri_glass.tga
		normalmap sharp/none.tga
	endif
	fullbrightmap sharp/old/pri_glass_glow.tga
	program defaultwall
	{
		map $diffuse
	}
}

pri_roof
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pri_roof.tga
		normalmap sharp/pri_roof_norm.tga
	else
		diffusemap sharp/old/pri_roof.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

pri_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pri_wall.tga
		normalmap sharp/pri_wall_norm.tga
	else
		diffusemap sharp/old/pri_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

pri_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pri_wall2.tga
		normalmap sharp/pri_wall2_norm.tga
	else
		diffusemap sharp/old/pri_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

pst_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pst_crack.tga
		normalmap sharp/pst_crack_norm.tga
	else
		diffusemap sharp/old/pst_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

pst_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pst_floor.tga
		normalmap sharp/pst_floor_norm.tga
	else
		diffusemap sharp/old/pst_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

pst_floor2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pst_floor2.tga
		normalmap sharp/pst_floor2_norm.tga
	else
		diffusemap sharp/old/pst_floor2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

pst_trim
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pst_trim.tga
		normalmap sharp/pst_trim_norm.tga
	else
		diffusemap sharp/old/pst_trim.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

pst_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pst_wall.tga
		normalmap sharp/pst_wall_norm.tga
	else
		diffusemap sharp/old/pst_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

pst_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/pst_wall2.tga
		normalmap sharp/pst_wall2_norm.tga
	else
		diffusemap sharp/old/pst_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

qdc_blade
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/qdc_blade.tga
		normalmap sharp/qdc_blade_norm.tga
	else
		diffusemap sharp/old/qdc_blade.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

qdc_boom
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/qdc_boom.tga
		normalmap sharp/qdc_boom_norm.tga
	else
		diffusemap sharp/old/qdc_boom.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

qdc_boomtop
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/qdc_boomtop.tga
		normalmap sharp/qdc_boomtop_norm.tga
	else
		diffusemap sharp/old/qdc_boomtop.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

qdc_grate
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/qdc_grate.tga
		normalmap sharp/qdc_grate_norm.tga
	else
		diffusemap sharp/old/qdc_grate.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

qdc_lock_g
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/qdc_lock_g.tga
		normalmap sharp/qdc_lock_g_norm.tga
	else
		diffusemap sharp/old/qdc_lock_g.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

qdc_lock_s
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/qdc_lock_s.tga
		normalmap sharp/qdc_lock_s_norm.tga
	else
		diffusemap sharp/old/qdc_lock_s.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

qdc_metal
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/qdc_metal.tga
		normalmap sharp/qdc_metal_norm.tga
	else
		diffusemap sharp/old/qdc_metal.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

qdc_pylon
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/qdc_pylon.tga
		normalmap sharp/qdc_pylon_norm.tga
	else
		diffusemap sharp/old/qdc_pylon.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

qdc_urn
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/qdc_urn.tga
		normalmap sharp/qdc_urn_norm.tga
	else
		diffusemap sharp/old/qdc_urn.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

rim_carve
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/rim_carve.tga
		normalmap sharp/rim_carve_norm.tga
	else
		diffusemap sharp/old/rim_carve.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

rim_log
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/rim_log.tga
		normalmap sharp/rim_log_norm.tga
	else
		diffusemap sharp/old/rim_log.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

rim_path
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/rim_path.tga
		normalmap sharp/rim_path_norm.tga
	else
		diffusemap sharp/old/rim_path.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

rim_red
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/rim_red.tga
		normalmap sharp/rim_red_norm.tga
	else
		diffusemap sharp/old/rim_red.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

rim_rock
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/rim_rock.tga
		normalmap sharp/rim_rock_norm.tga
	else
		diffusemap sharp/old/rim_rock.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

rim_roof
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/rim_roof.tga
		normalmap sharp/rim_roof_norm.tga
	else
		diffusemap sharp/old/rim_roof.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

rim_snow
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/rim_snow.tga
		normalmap sharp/rim_snow_norm.tga
	else
		diffusemap sharp/old/rim_snow.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

rim_snow2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/rim_snow2.tga
		normalmap sharp/rim_snow2_norm.tga
	else
		diffusemap sharp/old/rim_snow2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

sal_bank
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/sal_bank.tga
		normalmap sharp/sal_bank_norm.tga
	else
		diffusemap sharp/old/sal_bank.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

sal_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/sal_crack.tga
		normalmap sharp/sal_crack_norm.tga
	else
		diffusemap sharp/old/sal_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

sal_crust
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/sal_crust.tga
		normalmap sharp/sal_crust_norm.tga
	else
		diffusemap sharp/old/sal_crust.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

sal_path
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/sal_path.tga
		normalmap sharp/sal_path_norm.tga
	else
		diffusemap sharp/old/sal_path.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

sal_rock
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/sal_rock.tga
		normalmap sharp/sal_rock_norm.tga
	else
		diffusemap sharp/old/sal_rock.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

sal_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/sal_wall.tga
		normalmap sharp/sal_wall_norm.tga
	else
		diffusemap sharp/old/sal_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

sal_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/sal_wall2.tga
		normalmap sharp/sal_wall2_norm.tga
	else
		diffusemap sharp/old/sal_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

sal_wet
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/sal_wet.tga
		normalmap sharp/sal_wet_norm.tga
	else
		diffusemap sharp/old/sal_wet.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_comp
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_comp.tga
		normalmap sharp/tec_comp_norm.tga
	else
		diffusemap sharp/old/tec_comp.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_comp2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_comp2.tga
		normalmap sharp/tec_comp2_norm.tga
	else
		diffusemap sharp/old/tec_comp2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_crack.tga
		normalmap sharp/tec_crack_norm.tga
	else
		diffusemap sharp/old/tec_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_crate
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_crate.tga
		normalmap sharp/tec_crate_norm.tga
	else
		diffusemap sharp/old/tec_crate.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_crate2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_crate2.tga
		normalmap sharp/tec_crate2_norm.tga
	else
		diffusemap sharp/old/tec_crate2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_cratet
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_cratet.tga
		normalmap sharp/tec_cratet_norm.tga
	else
		diffusemap sharp/old/tec_cratet.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_cratet2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_cratet2.tga
		normalmap sharp/tec_cratet2_norm.tga
	else
		diffusemap sharp/old/tec_cratet2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_door
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_door.tga
		normalmap sharp/tec_door_norm.tga
	else
		diffusemap sharp/old/tec_door.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_doorx
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_doorx.tga
		normalmap sharp/tec_doorx_norm.tga
	else
		diffusemap sharp/old/tec_doorx.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_floor.tga
		normalmap sharp/tec_floor_norm.tga
	else
		diffusemap sharp/old/tec_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_floor2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_floor2.tga
		normalmap sharp/tec_floor2_norm.tga
	else
		diffusemap sharp/old/tec_floor2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_lamp
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_lamp.tga
		normalmap sharp/tec_lamp_norm.tga
	else
		diffusemap sharp/old/tec_lamp.tga
		normalmap sharp/none.tga
	endif
	fullbrightmap sharp/old/tec_lamp_glow.tga
	program defaultwall
	{
		map $diffuse
	}
}

tec_metal
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_metal.tga
		normalmap sharp/tec_metal_norm.tga
	else
		diffusemap sharp/old/tec_metal.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_pillar
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_pillar.tga
		normalmap sharp/tec_pillar_norm.tga
	else
		diffusemap sharp/old/tec_pillar.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_trim
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_trim.tga
		normalmap sharp/tec_trim_norm.tga
	else
		diffusemap sharp/old/tec_trim.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_wall.tga
		normalmap sharp/tec_wall_norm.tga
	else
		diffusemap sharp/old/tec_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

tec_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/tec_wall2.tga
		normalmap sharp/tec_wall2_norm.tga
	else
		diffusemap sharp/old/tec_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

und_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/und_crack.tga
		normalmap sharp/und_crack_norm.tga
	else
		diffusemap sharp/old/und_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

und_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/und_floor.tga
		normalmap sharp/und_floor_norm.tga
	else
		diffusemap sharp/old/und_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

und_floor2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/und_floor2.tga
		normalmap sharp/und_floor2_norm.tga
	else
		diffusemap sharp/old/und_floor2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

und_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/und_wall.tga
		normalmap sharp/und_wall_norm.tga
	else
		diffusemap sharp/old/und_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

und_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/und_wall2.tga
		normalmap sharp/und_wall2_norm.tga
	else
		diffusemap sharp/old/und_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_banner
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_banner.tga
		normalmap sharp/vil_banner_norm.tga
	else
		diffusemap sharp/old/vil_banner.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_beam
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_beam.tga
		normalmap sharp/vil_beam_norm.tga
	else
		diffusemap sharp/old/vil_beam.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_blight
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_blight.tga
		normalmap sharp/vil_blight_norm.tga
	else
		diffusemap sharp/old/vil_blight.tga
		normalmap sharp/none.tga
	endif
	fullbrightmap sharp/old/vil_blight_glow.tga
	program defaultwall
	{
		map $diffuse
	}
}

vil_block
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_block.tga
		normalmap sharp/vil_block_norm.tga
	else
		diffusemap sharp/old/vil_block.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_castle
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_castle.tga
		normalmap sharp/vil_castle_norm.tga
	else
		diffusemap sharp/old/vil_castle.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_crop
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_crop.tga
		normalmap sharp/vil_crop_norm.tga
	else
		diffusemap sharp/old/vil_crop.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_dirt
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_dirt.tga
		normalmap sharp/vil_dirt_norm.tga
	else
		diffusemap sharp/old/vil_dirt.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_door
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_door.tga
		normalmap sharp/vil_door_norm.tga
	else
		diffusemap sharp/old/vil_door.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_glass
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_glass.tga
		normalmap sharp/vil_glass_norm.tga
	else
		diffusemap sharp/old/vil_glass.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_grass
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_grass.tga
		normalmap sharp/vil_grass_norm.tga
	else
		diffusemap sharp/old/vil_grass.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_moss
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_moss.tga
		normalmap sharp/vil_moss_norm.tga
	else
		diffusemap sharp/old/vil_moss.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_path
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_path.tga
		normalmap sharp/vil_path_norm.tga
	else
		diffusemap sharp/old/vil_path.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_rock
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_rock.tga
		normalmap sharp/vil_rock_norm.tga
	else
		diffusemap sharp/old/vil_rock.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_rock2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_rock2.tga
		normalmap sharp/vil_rock2_norm.tga
	else
		diffusemap sharp/old/vil_rock2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_roof
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_roof.tga
		normalmap sharp/vil_roof_norm.tga
	else
		diffusemap sharp/old/vil_roof.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_roof2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_roof2.tga
		normalmap sharp/vil_roof2_norm.tga
	else
		diffusemap sharp/old/vil_roof2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_scar
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_scar.tga
		normalmap sharp/vil_scar_norm.tga
	else
		diffusemap sharp/old/vil_scar.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_slab
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_slab.tga
		normalmap sharp/vil_slab_norm.tga
	else
		diffusemap sharp/old/vil_slab.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_slag
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_slag.tga
		normalmap sharp/vil_slag_norm.tga
	else
		diffusemap sharp/old/vil_slag.tga
		normalmap sharp/none.tga
	endif
	fullbrightmap sharp/old/vil_slag_glow.tga
	program defaultwall
	{
		map $diffuse
	}
}

vil_soil
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_soil.tga
		normalmap sharp/vil_soil_norm.tga
	else
		diffusemap sharp/old/vil_soil.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_star
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_star.tga
		normalmap sharp/vil_star_norm.tga
	else
		diffusemap sharp/old/vil_star.tga
		normalmap sharp/none.tga
	endif
	fullbrightmap sharp/old/vil_star_glow.tga
	program defaultwall
	{
		map $diffuse
	}
}

vil_thatch
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_thatch.tga
		normalmap sharp/vil_thatch_norm.tga
	else
		diffusemap sharp/old/vil_thatch.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_timber
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_timber.tga
		normalmap sharp/vil_timber_norm.tga
	else
		diffusemap sharp/old/vil_timber.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_wall.tga
		normalmap sharp/vil_wall_norm.tga
	else
		diffusemap sharp/old/vil_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_wheat
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_wheat.tga
		normalmap sharp/vil_wheat_norm.tga
	else
		diffusemap sharp/old/vil_wheat.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

vil_window
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/vil_window.tga
		normalmap sharp/vil_window_norm.tga
	else
		diffusemap sharp/old/vil_window.tga
		normalmap sharp/none.tga
	endif
	fullbrightmap sharp/old/vil_window_glow.tga
	program defaultwall
	{
		map $diffuse
	}
}

voi_crack
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/voi_crack.tga
		normalmap sharp/voi_crack_norm.tga
	else
		diffusemap sharp/old/voi_crack.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

voi_door
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/voi_door.tga
		normalmap sharp/voi_door_norm.tga
	else
		diffusemap sharp/old/voi_door.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

voi_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/voi_floor.tga
		normalmap sharp/voi_floor_norm.tga
	else
		diffusemap sharp/old/voi_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

voi_floor2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/voi_floor2.tga
		normalmap sharp/voi_floor2_norm.tga
	else
		diffusemap sharp/old/voi_floor2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

voi_pillar
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/voi_pillar.tga
		normalmap sharp/voi_pillar_norm.tga
	else
		diffusemap sharp/old/voi_pillar.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

voi_trim
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/voi_trim.tga
		normalmap sharp/voi_trim_norm.tga
	else
		diffusemap sharp/old/voi_trim.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

voi_wall
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/voi_wall.tga
		normalmap sharp/voi_wall_norm.tga
	else
		diffusemap sharp/old/voi_wall.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

voi_wall2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/voi_wall2.tga
		normalmap sharp/voi_wall2_norm.tga
	else
		diffusemap sharp/old/voi_wall2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

wod_ash
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/wod_ash.tga
		normalmap sharp/wod_ash_norm.tga
	else
		diffusemap sharp/old/wod_ash.tga
		normalmap sharp/none.tga
	endif
	fullbrightmap sharp/old/wod_ash_glow.tga
	program defaultwall
	{
		map $diffuse
	}
}

wod_bank
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/wod_bank.tga
		normalmap sharp/wod_bank_norm.tga
	else
		diffusemap sharp/old/wod_bank.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

wod_floor
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/wod_floor.tga
		normalmap sharp/wod_floor_norm.tga
	else
		diffusemap sharp/old/wod_floor.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

wod_floor2
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/wod_floor2.tga
		normalmap sharp/wod_floor2_norm.tga
	else
		diffusemap sharp/old/wod_floor2.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

wod_mud
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/wod_mud.tga
		normalmap sharp/wod_mud_norm.tga
	else
		diffusemap sharp/old/wod_mud.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}

wod_rock
{
	surfaceparm noshadows
	if $qdc_sharp
		diffusemap sharp/wod_rock.tga
		normalmap sharp/wod_rock_norm.tga
	else
		diffusemap sharp/old/wod_rock.tga
		normalmap sharp/none.tga
	endif
	program defaultwall
	{
		map $diffuse
	}
}
