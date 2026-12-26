extends SceneTree
## Offline periodic aggregate, mineral stains and fractured bitumen.
## RG = surface slopes, B = diffuse variation, A = roughness / weathering.
const N := 1024

func _initialize() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 229
	noise.fractal_octaves = 5
	noise.frequency = .005
	var stains := noise.get_seamless_image(N,N,false,false,.15)
	noise.frequency = .24
	noise.fractal_octaves = 3
	var grit := noise.get_seamless_image(N,N,false,false,.1)
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	noise.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	noise.frequency = .006
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.domain_warp_enabled = true
	noise.domain_warp_frequency = .05
	noise.domain_warp_amplitude = 14
	var faults := noise.get_seamless_image(N,N,false,false,.1)
	var data := Image.create_empty(N,N,false,Image.FORMAT_RGBA8)
	var h := PackedFloat32Array()
	h.resize(N*N)
	for y in N:
		for x in N:
			var stain := stains.get_pixel(x,y).r
			var stone := grit.get_pixel(x,y).r
			var crack := (1.-smoothstep(.0,.037,faults.get_pixel(x,y).r))*smoothstep(.46,.64,stain)
			var speck := smoothstep(.67,.88,stone)
			var tone := .49 + .58*(stone-.5) + .23*(stain-.5) + .21*speck - .32*crack
			h[y*N+x] = stone*.46 + speck*.12 - crack*.38
			data.set_pixel(x,y,Color(.5,.5,tone,stain))
	for y in N:
		for x in N:
			var c := data.get_pixel(x,y)
			c.r = .5 + h[y*N+(x+N-1)%N] - h[y*N+(x+1)%N]
			c.g = .5 + h[((y+N-1)%N)*N+x] - h[((y+1)%N)*N+x]
			data.set_pixel(x,y,c)
	data.generate_mipmaps()
	var texture := ImageTexture.create_from_image(data)
	var result := ResourceSaver.save(texture,"res://shooter/mineral.res",ResourceSaver.FLAG_COMPRESS)
	quit(result)
