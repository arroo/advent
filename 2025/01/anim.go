package main

import (
	"bytes"
	"encoding/binary"
	"fmt"
	"math"
	"os"
	"os/exec"
	"strconv"
	"sync"
)

var PI = 4 * math.Atan2(1, 1)

func clamp(x, _min, _max float64) float64 {
	if x < _min {
		return _min
	} else if x > _max {
		return _max
	}
	return x
}

func step(edge, x float64) float64 {
	if x < edge {
		return 0
	}

	return 1
}

func fract(x float64) float64 { return x - math.Floor(x) }

// Vector types

type Vec2 struct {
	x, y float64
}

func (v Vec2) Vec3(z float64) Vec3    { return Vec3{v.x, v.y, z} }
func (v Vec2) Vec4(z, w float64) Vec4 { return Vec4{v.x, v.y, z, w} }

func (v Vec2) apply(f func(float64) float64) Vec2 { return Vec2{f(v.x), f(v.y)} }

func (v1 Vec2) each(v2 Vec2, f func(float64, float64) float64) Vec2 {
	return Vec2{f(v1.x, v2.x), f(v1.y, v2.y)}
}

func (v Vec2) Sqrt() Vec2 { return v.apply(math.Sqrt) }

func (v Vec2) Clamp(_min, _max float64) Vec2 {
	return v.apply(func(f float64) float64 { return clamp(f, _min, _max) })
}

func (v1 Vec2) Add(v2 Vec2) Vec2 { return Vec2{v1.x + v2.x, v1.y + v2.y} }

func (v1 Vec2) Subtract(v2 Vec2) Vec2 { return Vec2{v1.x - v2.x, v1.y - v2.y} }

func (v Vec2) Plus(s float64) Vec2         { return Vec2{v.x + s, v.y + s} }
func (v Vec2) Scale(s float64) Vec2        { return Vec2{v.x * s, v.y * s} }
func (v Vec2) DivideScalar(s float64) Vec2 { return Vec2{v.x / s, v.y / s} }

func (v1 Vec2) DivideV(v2 Vec2) Vec2 {
	return v1.each(v2, func(f1, f2 float64) float64 { return f1 / f2 })
}

func (v1 Vec2) Dot(v2 Vec2) float64 { return v1.x*v2.x + v1.y*v2.y }

func (v Vec2) Cos() Vec2 { return v.apply(math.Cos) }

func (v Vec2) YX() Vec2 { return Vec2{v.y, v.x} }

func (v Vec2) XYY() Vec3 { return Vec3{v.x, v.y, v.y} }
func (v Vec2) YXY() Vec3 { return Vec3{v.y, v.x, v.y} }
func (v Vec2) YYX() Vec3 { return Vec3{v.y, v.y, v.x} }

func (v Vec2) Abs() Vec2 { return v.apply(math.Abs) }

func (v1 Vec2) Mult(v2 Vec2) Vec2 {
	return v1.each(v2, func(f1, f2 float64) float64 { return f1 * f2 })
}

func (v Vec2) XYYX() Vec4 { return Vec4{v.x, v.y, v.y, v.x} }

func (v Vec2) PowBase(e float64) Vec2 {
	return v.apply(func(f float64) float64 { return math.Pow(f, e) })
}
func (v Vec2) PowExp(b float64) Vec2 {
	return v.apply(func(f float64) float64 { return math.Pow(b, f) })
}

// my guess at what this is supposed to do...
// func (v1 Vec2) PowV2(v2 Vec2) Vec2 { return Vec2{math.Pow(v1.x, iv2.x), math.Pow(v1.y, v2.y)} }
func (v1 Vec2) PowV2(v2 Vec2) Vec2 { return v1.each(v2, math.Pow) }

func (v Vec2) MMult(m Matrix2) Vec2 { return Vec2{v.Dot(m.One()), v.Dot(m.Two())} }

func (v Vec2) Length() float64 { return math.Sqrt(v.Dot(v)) }

type Vec3 struct {
	x, y, z float64
}

func (v Vec3) XY() Vec2 { return Vec2{v.x, v.y} }
func (v Vec3) XZ() Vec2 { return Vec2{v.x, v.z} }

func (v Vec3) YZX() Vec3 { return Vec3{v.y, v.z, v.x} }
func (v Vec3) ZXY() Vec3 { return Vec3{v.z, v.x, v.y} }

func (v Vec3) Vec4(w float64) Vec4 { return Vec4{v.x, v.y, v.z, w} }

func (v Vec3) apply(f func(float64) float64) Vec3 { return Vec3{f(v.x), f(v.y), f(v.z)} }
func (v1 Vec3) each(v2 Vec3, f func(float64, float64) float64) Vec3 {
	return Vec3{f(v1.x, v2.x), f(v1.y, v2.y), f(v1.z, v2.z)}
}

func (v Vec3) Normalize() Vec3 {
	return v.Divide(v.Length())
	//length := v.Length() // better not be 0
	//return v.apply(func(f float64) float64 { return f / length })
}

func (v Vec3) Length() float64 { return math.Sqrt(v.Dot(v)) }

func (v1 Vec3) Min(v2 Vec3) Vec3 { return v1.each(v2, math.Min) }

func (v1 Vec3) Max(v2 Vec3) Vec3 { return v1.each(v2, math.Max) }

func (v Vec3) Sqrt() Vec3 { return v.apply(math.Sqrt) }

func (v1 Vec3) StepV3(v2 Vec3) Vec3 { return v1.each(v2, step) }

func (v Vec3) PowV3(exp Vec3) Vec3 {
	return Vec3{
		math.Pow(v.x, exp.x),
		math.Pow(v.y, exp.y),
		math.Pow(v.z, exp.z),
	}
}

func (v1 Vec3) Dot(v2 Vec3) float64 { return v1.x*v2.x + v1.y*v2.y + v1.z*v2.z }

func (v Vec3) Plus(s float64) Vec3 { return v.apply(func(f float64) float64 { return f + s }) }

func (v1 Vec3) Add(v2 Vec3) Vec3 { return v1.each(v2, func(f1, f2 float64) float64 { return f1 + f2 }) }

func (v Vec3) Scale(s float64) Vec3 { return v.apply(func(f float64) float64 { return f * s }) }

func (v1 Vec3) Mult(v2 Vec3) Vec3 {
	return v1.each(v2, func(f1, f2 float64) float64 { return f1 * f2 })
}

func (v Vec3) Floor() Vec3 { return v.apply(math.Floor) }

func (v Vec3) Divide(s float64) Vec3 { return v.apply(func(f float64) float64 { return f / s }) }

func (v Vec3) Sign() Vec3 {
	return v.apply(func(f float64) float64 {
		if f > 0 {
			return 1
		}
		if f < 0 {
			return -1
		}
		return 0
	})
}

func (v Vec3) Reflect(n Vec3) Vec3 {

	n = n.Normalize()

	return n.Scale(-2 * n.Dot(v)).Add(v)
}

func (v Vec3) Clamp(_min, _max float64) Vec3 {
	return v.apply(func(f float64) float64 { return clamp(f, _min, _max) })
}

type Vec4 struct {
	x, y, z, w float64
}

func (v1 Vec4) each(v2 Vec4, f func(float64, float64) float64) Vec4 {
	return Vec4{
		f(v1.x, v2.x),
		f(v1.y, v2.y),
		f(v1.z, v2.z),
		f(v1.w, v2.w),
	}
}

func (v Vec4) apply(f func(float64) float64) Vec4 { return Vec4{f(v.x), f(v.y), f(v.z), f(v.w)} }

func (v Vec4) Scale(s float64) Vec4 { return v.apply(func(f float64) float64 { return f * s }) }

func (v Vec4) Plus(s float64) Vec4 { return v.apply(func(f float64) float64 { return f + s }) }

func (v1 Vec4) Add(v2 Vec4) Vec4 { return v1.each(v2, func(f1, f2 float64) float64 { return f1 + f2 }) }

func (v1 Vec4) Max(v2 Vec4) Vec4 { return v1.each(v2, math.Max) }

func (v Vec4) Fract() Vec4 { return v.apply(fract) }

func (v Vec4) Exp() Vec4 { return v.apply(math.Exp) }

func (v1 Vec4) Divide(v2 Vec4) Vec4 {
	return v1.each(v2, func(f1, f2 float64) float64 { return f1 / f2 })
}

func (v1 Vec4) Mult(v2 Vec4) Vec4 {
	return v1.each(v2, func(f1, f2 float64) float64 { return f1 * f2 })
}

func (v Vec4) Tanh() Vec4 { return v.apply(math.Tanh) }

func (v Vec4) Sin() Vec4 { return v.apply(math.Sin) }

func (v Vec4) Clamp(_min, _max float64) Vec4 {
	return v.apply(func(f float64) float64 { return clamp(f, _min, _max) })
}

// Matric types
type Matrix2 struct {
	A Vec2
	B Vec2
}

// 2D rotation. Always handy.
func Rot(th float64) Matrix2 {
	cs := math.Cos(th)
	si := math.Sin(th)

	return Matrix2{
		Vec2{cs, si},
		Vec2{-si, cs},
	}
}

func (m Matrix2) One() Vec2 { return Vec2{m.A.x, m.B.x} }
func (m Matrix2) Two() Vec2 { return Vec2{m.A.y, m.B.y} }

// Frame manipulation

type FrameInput struct {
	width, height int
	number        int
	time          float64
}

type FrameFunction interface {
	Render(FrameInput) Canvas
}

func PPMSample(fi FrameInput) Canvas {
	width := fi.width
	height := fi.height
	frame := fi.number

	r := Vec2{float64(width), float64(height)}
	t := (float64(frame) / 240) * 2 * PI

	canvas := NewCanvas(width, height)
	for y := 0; y < height; y++ {
		for x := 0; x < width; x++ {
			o := Vec4{}

			FC := Vec2{float64(x), float64(height - 1 - y)}

			p := FC.Scale(2).Subtract(r).DivideScalar(r.y)

			l := 4 - 4*math.Abs(0.7-p.Dot(p))
			v := p.Scale(l)

			i := Vec2{}
			for i.y < 8 {
				i.y += 1.0

				v = v.Add(v.YX().Scale(i.y).Add(i).Plus(t).Cos().DivideScalar(i.y).Plus(0.7))

				absV := math.Abs(v.x - v.y)
				o = o.Add(v.XYYX().Sin().Plus(1).Scale(absV))
			}

			o = Vec4{-1, 1, 2, 0}.Scale(-p.y).Plus(l - 4).Exp().Scale(5).Divide(o).Tanh()

			packed := uint32(((int(o.x*255) & 255) << 16) |
				((int(o.y*255) & 255) << 8) |
				(int(o.z*255) & 255))

			buf := [4]byte{}
			binary.BigEndian.PutUint32(buf[0:4], packed)

			canvas.SetPixel(x, y, buf[1], buf[2], buf[3])
		}
	}

	return canvas
}

// 3D Voronoi-like function. Cheap, low quality, 1st and 2nd order 3D Voronoi imitation.
//
// I wrote this a while back because I wanted a stand-alone algorithm fast enough to produce regular, or
// 2nd order, Voronoi-looking patterns in a raymarching setting. Anyway, this is what I came up with.
// Obviously, it wouldn't pass as genuine 3D Voronoi, but there's only so much you can do with a few lines.
// Even so, it has a Voronoi feel to it. Hence, Voronesque.
//
// Here's a rough explanation of how it works: Instead of partitioning space into cubes, partition it into
// its simplex form, namely tetrahedrons. Use the four tetrahedral vertices to create some random falloff
// values, then pick off the two highest, or lowest, depending on perspective. That's it. If you'd like to
// know more, the function is roughly commented, plus there's a simplex noise related link below that should
// make it more clear.
//
// Credits: Ken Perlin, the creator of simplex noise, of course. Stefan Gustavson's paper - "Simplex Noise
// Demystified." IQ, other "ShaderToy.com" people, Brian Sharpe (does interesting work), etc.
//
// My favorite simplex-related write up: "Simplex Noise, keeping it simple." - Jasper Flick?
// http://catlikecoding.com/unity/tutorials/simplex-noise/
func Voronesque(p Vec3) float64 {

	//return p.Dot(Vec3{.333333, .333333, .333333})

	/*
		vec3 i = floor(p + dot(p, vec3(.333333))) ;
	*/

	// Skewing the cubic grid, then determining the first vertex.
	i := p.Plus(p.Dot(Vec3{.333333, .333333, .333333})).Floor()

	//return i.y

	//p = p.Add(i.Plus(i.Dot(Vec3{.166666, .166666, .166666})).Scale(-1))
	//p = p - (i + dot(i, vec3(.166666)))

	p = i.Plus(-i.Dot(Vec3{.166666, .166666, .166666})).Scale(-1).Add(p)
	//p = p - (i - dot(i, vec3(.166666)))

	//return p.y

	//return i.y

	// Breaking the skewed cube into tetrahedra with partitioning planes, then determining which side of the
	// intersecting planes the skewed point is on. Ie: Determining which tetrahedron the point is in.
	i1 := p.YZX().StepV3(p)
	//return i1.x

	i2 := i1.ZXY().Scale(-1).Plus(1).Max(i1)
	i1 = i1.ZXY().Scale(-1).Plus(1).Min(i1)
	//return i1.x
	//vec3 i1 = step(p.yzx, p), i2 = max(i1, 1. - i1.zxy); i1 = min(i1, 1. - i1.zxy);

	// Using the above to calculate the other three vertices. Now we have all four tetrahedral vertices.
	p1 := i1.Scale(-1).Add(p).Plus(.166666)
	p2 := i2.Scale(-1).Add(p).Plus(.333333)
	p3 := p.Plus(-.5)
	//vec3 p1 = p - i1 + .166666, p2 = p - i2 + .333333, p3 = p - .5;

	//return p1.x

	rnd := Vec3{7, 157, 113}
	//vec3 rnd = vec3(7, 157, 113); // I use this combination to pay homage to Shadertoy.com. :)

	// Falloff values from the skewed point to each of the tetrahedral points.
	v := Vec4{p.Dot(p), p1.Dot(p1), p2.Dot(p2), p3.Dot(p3)}.Scale(-1).Plus(0.5).Max(Vec4{0, 0, 0, 0})
	//vec4 v = max(0.5 - vec4(dot(p, p), dot(p1, p1), dot(p2, p2), dot(p3, p3)), 0.);
	//return v.x

	// Assigning four random values to each of the points above.
	d := Vec4{
		i.Dot(rnd),
		i.Add(i1).Dot(rnd),
		i.Add(i2).Dot(rnd),
		i.Plus(1).Dot(rnd),
	}
	//vec4 d = vec4( dot(i, rnd), dot(i + i1, rnd), dot(i + i2, rnd), dot(i + 1., rnd) );
	//return d.y

	// Further randomizing "d," then combining it with "v" to produce the final random falloff values.
	// Range [0, 1]
	d = d.Sin().Scale(262144).Fract().Mult(v).Scale(2)
	//d = fract(sin(d)*262144.)*v*2.;

	// Reusing "v" to determine the largest, and second largest falloff values. Analogous to distance.
	v.x = math.Max(d.x, d.y)
	v.y = math.Max(d.z, d.w)
	v.z = math.Max(math.Min(d.x, d.y), math.Min(d.z, d.w))
	v.w = math.Min(v.x, v.y)
	//v.x = max(d.x, d.y), v.y = max(d.z, d.w), v.z = max(min(d.x, d.y), min(d.z, d.w)), v.w = min(v.x, v.y);

	// Maximum minus second order, for that beveled Voronoi look. Range [0, 1].
	return math.Max(v.x, v.y) - math.Max(v.z, v.w)

	//return max(v.x, v.y); // Maximum, or regular value for the regular Voronoi aesthetic.  Range [0, 1].
}

// yoinked from https://www.shadertoy.com/view/4lSXzh
func TracedMinkowskiTube(fi FrameInput) Canvas {

	width := fi.width
	height := fi.height

	canvas := NewCanvas(width, height)

	iResolution := Vec3{float64(width), float64(height), 0}
	iTime := fi.time

	for y := 0; y < height; y++ {
		for x := 0; x < width; x++ {

			fragColor := Vec4{}
			fragCoord := Vec2{float64(x), float64(height - 1 - y)}

			if false {
				i := (math.Sin(iTime) + 1) / 2
				fragColor = Vec4{i, i, i, 1}
				canvas.SetPixelVec401(x, y, fragColor)
				continue
			}

			/*
				fragColor = fragCoord.DivideV(iResolution.XY()).Vec4(0, 1)
				canvas.SetPixelVec401(x, y, fragColor)
				continue
			/**/

			// Screen coordinates, plus some movement about the center.
			uv := iResolution.XY().Scale(-.5).Add(fragCoord).DivideScalar(iResolution.y).Add(Vec2{.5 * math.Cos(iTime*.5), .25 * math.Sin(iTime*.5)})

			//canvas.SetPixelVec401(x, y, uv.Vec4(0, 1))
			//continue

			// Unit direction ray.
			rd := uv.Vec3(1).Normalize()
			if true {
				m := Rot(math.Sin(iTime*.25) * .5)
				rdxy := rd.XY().MMult(m) // Very subtle look around, just to show it's a 3D effect.
				rd.x = rdxy.x
				rd.y = rdxy.y
				rdxz := rd.XZ().MMult(m)
				rd.x = rdxz.x
				rd.z = rdxz.y
			}

			/*
				fragColor = rd.Clamp(0, 1).Sqrt().Vec4(1)
				canvas.SetPixelVec401(x, y, fragColor)
				continue/**/

			// Screen color. Initialized to black.
			col := Vec3{}

			// Ray intersection of a cylinder (radius one) - centered at the origin - from a ray-origin that has XY
			// coordinates also centered at the origin.
			//float sDist = max(dot(rd.xy, rd.xy), 1e-16); // Analogous to the surface function.
			//sDist = 1./sqrt(sDist); // Ray origin to surface distance.

			// Same as above, but using a Minkowski distance and scaling factor. I tried it on a whim, and it seemed
			// to work. I know, not scientific at all, but it kind of makes sense. They'll let anyone get behind a
			// computer these days. :)
			scale := Vec2{.75, 1}
			power := float64(6)
			// Analogous to the surface function.

			/*
				fragColor = scale.Vec3(power).Vec4(1)
				canvas.SetPixelVec401(x, y, fragColor)
				continue
				/**/

			sDist := math.Max(
				//scale.Scale(rd.XY().Length()).PowV2(Vec2{power, 0}).Dot(Vec2{1, 0}),
				scale.Mult(rd.XY().Abs()).PowV2(Vec2{power, power}).Dot(Vec2{1, 1}),
				1e-16,
			)
			/*
				float sDist = max(
					dot(
						pow(
							abs(rd.xy) * scale,
							vec2(power)
						),
						vec2(1)
					),
					1e-16
				);
			*/

			sDist = 1 / math.Pow(sDist, 1/power) // Ray origin to surface distance.

			//fragColor = rd.XY().Vec3(sDist).Clamp(0, 1).Sqrt().Vec4(1)
			//canvas.SetPixelVec401(x, y, fragColor)
			//continue

			//if sDist > 1e-8 {

			// Using the the distance "sDist" above to calculate the surface position. Ie: sp = ro + rd*t;
			// I've hardcoded "ro" to reduce line count. Note that "ro.xy" is centered on zero. The cheap
			// ray-intersection formula above relies on that.
			sp := rd.Scale(sDist).Add(Vec3{0, 0, iTime * 2})

			if false {
				fragColor = sp.Clamp(0, 1).Sqrt().Vec4(1)
				canvas.SetPixelVec401(x, y, fragColor)
				continue
			}

			//fragColor = sp.Vec4(1)
			//fragColor = rd.Clamp(0, 1).Sqrt().Vec4(1)
			//canvas.SetPixelVec401(x, y, fragColor)
			//continue

			// The surface normal. Based on the derivative of the surface description function. See above.
			//vec3 sn = normalize(vec3(-sp.xy, 0.)); // Cylinder normal.
			//vec3 sn = normalize(
			//     -sign(sp) * vec3(
			//          pow(           abs(sp.xy)*scale,            vec2(power-1.) ),
			//          0.)
			//); // Minkowski normal.

			sn := scale.Mult(sp.XY().Abs()).PowV2(Vec2{power - 1, power - 1}).Vec3(0).Mult(sp).Scale(-1)

			if false {
				fragColor = sn.Clamp(0, 1).Sqrt().Vec4(1)
				canvas.SetPixelVec401(x, y, fragColor)
				continue
			}

			//fragColor = sn.Clamp(0, 1).Sqrt().Vec4(1)
			//canvas.SetPixelVec401(x, y, fragColor)
			//continue

			// Bump mapping.
			//
			// I wanted to make this example as simple as possible, but it's only a few extra lines. Note the
			// larger "eps" number. Increasing the value spreads the samples out, which effectively blurs the
			// result, thus reducing the jaggies. The downside is loss of bump precision, which isn't noticeable
			// in this particular example. Decrease the value to "0.001" to see what I'm talking about.
			//const vec2 eps = vec2(.025, 0.);
			eps := Vec2{0.025, 0}
			c := Voronesque(sp.Scale(2.5)) // Base value. Used below to color the surface.

			if false {
				fragColor = Vec3{c, 0, 0}.Clamp(0, 1).Sqrt().Vec4(1)
				canvas.SetPixelVec401(x, y, fragColor)
				continue
			}

			// 3D gradient vector... of sorts. Based on the bump function. In this case, Voronoi.

			gr := Vec3{
				Voronesque(eps.XYY().Scale(-1).Add(sp).Scale(2.5)),
				Voronesque(eps.YXY().Scale(-1).Add(sp).Scale(2.5)),
				Voronesque(eps.YYX().Scale(-1).Add(sp).Scale(2.5)),
			}.Plus(-c).Divide(eps.x)

			if false {
				fragColor = gr.Clamp(0, 1).Sqrt().Vec4(1)
				canvas.SetPixelVec401(x, y, fragColor)
				continue
			}

			gr.Add(sn.Scale(-sn.Dot(gr)))         // There's a reason for this... but I need more room. :)
			sn = sn.Add(gr.Scale(.1)).Normalize() // Combining the bump gradient vector with the object surface normal.

			if false {
				fragColor = sn.Clamp(0, 1).Sqrt().Vec4(1)
				canvas.SetPixelVec401(x, y, fragColor)
				continue
			}

			// Lighting.
			//
			// The light is hovering just in front of the viewer.
			lp := Vec3{0, 0, iTime*2 + 3}
			ld := sp.Scale(-1).Add(lp)          // Light direction.
			dist := math.Max(ld.Length(), .001) // Distance from light to the surface.
			ld = ld.Divide(dist)                // Use the distance to normalize "ld."

			// Light attenuation, based on the distance above.
			atten := math.Min(1.5/math.Max(1+dist*.25+dist*dist*.5, .001), 1)

			diff := math.Max(sn.Dot(ld), 0)                                               // Diffuse light value.
			spec := math.Pow(math.Max(ld.Scale(-1).Reflect(sn).Dot(rd.Scale(-1)), 0), 16) // Specular highlighting.
			// Adding some fake, reflective environment information.
			ref := Voronesque(rd.Reflect(sn).Scale(.5).Add(sp).Scale(2.5))

			// Coloring the surface with the Voronesque function that is used to bump the surface. See
			// "bump mapping" above.
			objCol := Vec3{1.5, 1, 1}.Scale(c*.97 + .03).Min(Vec3{1, 1, 1}).PowV3(Vec3{1, 3, 16}) // Cheap red palette.

			//objCol := Vec3{}

			/*
				vec3 objCol = pow(
					min(
						vec3(1.5, 1, 1)*(c*.97 + .03),
						1.
					),
					vec3(1, 3, 16)
				); // Cheap red palette.
			*/

			//vec3 objCol = pow(min(vec3(1.5, 1, 1)*(c*.97 + .03), 1.), vec3(1, 3, 16)); // Cheap red palette.
			//vec3 objCol = vec3(c*c*.9, c, c*c*.4); // Cheap green palette.
			//vec3 objCol = vec3(pow(c, 1.6), pow(c, 1.7), c); // Purpley blue.
			//vec3 objCol = vec3(c); // Grey scale.

			// Using the values above to produce the final color.
			//col = (objCol*(diff + ref*.25 + .25) + vec3(1., .8, .9)*ref*.25 + spec*vec3(.75, .9, 1.))*atten;

			col = objCol.Mult(Vec3{1, .9, .7}.Scale(spec).Plus(diff + ref*.35 + .25)).Add(Vec3{.25, .5, 1}.Scale(ref * (c + .35))).Scale(atten)
			//col = (objCol*(diff+ref*.35+.25+Vec3{1, .9, .7}*spec) + (c+.35)*Vec3{.25, .5, 1}*ref) * atten
			//col = ((vec3(1, .97, .92)*diff + ref*.5 + .25)*c + vec3(1., .8, .9)*ref*.3 +
			//        vec3(.75, .9, 1.)*spec)*atten;

			//}

			// Rough gamma correction.
			fragColor = col.Clamp(0, 1).Sqrt().Vec4(1)
			canvas.SetPixelVec401(x, y, fragColor)
		}
	}

	return canvas
}

type Pixel struct {
	r byte
	g byte
	b byte
}

type Canvas struct {
	width, height int
	canvas        []Pixel
}

func NewCanvas(width, height int) Canvas {
	return Canvas{
		width:  width,
		height: height,
		canvas: make([]Pixel, width*height),
	}
}

func (c Canvas) SetPixel(x, y int, r, g, b byte) {
	c.canvas[y*c.width+x] = Pixel{r, g, b}
}

func (c Canvas) SetPixelVec401(x, y int, v Vec4) {

	v = v.Clamp(0, 1)

	packed := uint32(((int(v.x*255) & 255) << 24) |
		((int(v.y*255) & 255) << 16) |
		((int(v.z*255) & 255) << 8) |
		(int(v.w*255) & 255))

	buf := [4]byte{}
	binary.BigEndian.PutUint32(buf[0:4], packed)

	// alpha is thrown away
	c.SetPixel(x, y, buf[0], buf[1], buf[2])
}

func (c Canvas) PPM() []byte {
	out := bytes.NewBufferString(fmt.Sprintf("P6 %d %d %d\n", c.width, c.height, 255))

	// premature optimization!
	out.Grow(len(c.canvas) * 3)

	for _, p := range c.canvas {
		out.WriteByte(p.r)
		out.WriteByte(p.g)
		out.WriteByte(p.b)
	}

	return out.Bytes()
}

func (c Canvas) WritePPM(name string) {

	fh, err := os.OpenFile(name, os.O_WRONLY|os.O_CREATE|os.O_TRUNC|os.O_SYNC, 0644)
	if err != nil {
		panic(fmt.Sprintf("could not write to ppm file (%s): %s", name, err.Error()))
	}

	do := func(fnName string, f func() error) {
		if err := f(); err != nil {
			panic(fmt.Sprintf("could not %s %s: %s", fnName, name, err.Error()))
		}
	}

	defer do("close", fh.Close)
	defer do("sync", fh.Sync)

	data := c.PPM()

	start := 0
	for start < len(data) {
		n, err := fh.Write(data[start:])
		if err != nil {
			panic(fmt.Sprintf("could not write to %s after %d bytes: %s", name, start, err.Error()))
		}
		start += n
	}
}

func WorkerStart(workFunc func(FrameInput) Canvas, queue <-chan FrameInput) {
	for i := range queue {
		canvas := workFunc(i)
		name := fmt.Sprintf("output-golang-%04d.ppm", i.number)
		canvas.WritePPM(name)
		fmt.Println("Generated", name)
	}
}

func main() {
	width, height := 640, 480
	width, height = 16*60, 9*60
	width, height = 640, 360 // shadertoy default viewport

	frames := 1200 // 20 seconds
	framesPerSecond := 60

	//frames = 1

	{
		workers := 16
		wg := sync.WaitGroup{}
		wg.Add(workers)

		q := make(chan FrameInput)
		for i := 0; i < workers; i++ {
			go func(i int) {
				defer wg.Done()

				WorkerStart(TracedMinkowskiTube, q)
				//WorkerStart(PPMSample, q)

				fmt.Println("Worker", i, "done")
			}(i)
		}

		for i := 0; i < frames; i++ {
			q <- FrameInput{
				width:  width,
				height: height,
				number: i,
				time:   float64(i) / float64(framesPerSecond),
			}
		}
		close(q)

		wg.Wait()
	}

	if frames > 1 {
		cmd := exec.Command("ffmpeg", "-r", strconv.Itoa(framesPerSecond), "-i", "output-golang-%04d.ppm" /*"-r", strconv.Itoa(framesPerSecond),*/, "output-golang.mp4", "-y")
		cmd.Stdout = os.Stdout
		cmd.Stderr = os.Stderr
		cmd.Run()

		exec.Command("bash", "-c", "rm *.ppm").Run()
	}

}
