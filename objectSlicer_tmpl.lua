--label:アニメーション効果
--track@amount:移動量,-100,100,10,1
--[[pixelshader@objectSlicer:
{{.ObjectSlicer}}
]]

obj.pixelshader("objectSlicer", "object", {"object"}, {amount}, "copy")
