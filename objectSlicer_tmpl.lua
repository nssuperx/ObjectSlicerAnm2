--label:アニメーション効果
--track@sliceAngle:角度,-360,360,10,1
--track@shiftAmount:移動量,-100,100,10,0.1
--track@shiftAmountTimes:移動量倍率,0,100,1,0.01
--track@shiftBias:移動量偏り,-1,1,0,0.01
--track@sliceCount:分割数,-100,100,10,1
--check@sliceWidthRandom:幅ランダム化,0
--track@sliceWidth:幅拡張,-100,1000,0,1
--select@fadeApplyType:フェード=0,なし=0,あり=1,両方=2
--track@fadeThreshold:フェード開始,-100,100,50,0.1
--select@colorApplyType:色付け=0,なし=0,あり=1,両方=2
--color@color:色,0xffffff
--track@colorThreshold:色付け開始,-100,100,50,0.1
--track@randSeed:乱数シード,0,10000,0,1
--[[pixelshader@objectSlicer:
{{.ObjectSlicer}}
]]

local r, g, b = RGB(color)
local angleRad = math.rad(sliceAngle or 0)

obj.pixelshader("objectSlicer", "object", {"object"}, {angleRad, shiftAmount, shiftAmountTimes, shiftBias, sliceCount, sliceWidthRandom, sliceWidth, fadeThreshold, r, g, b, colorThreshold, randSeed}, "copy", "clip")
