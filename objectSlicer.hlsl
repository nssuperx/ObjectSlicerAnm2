Texture2D src : register(t0);
cbuffer constant0 : register(b0) {
    float amount;
}

float4 objectSlicer(float4 pos : SV_Position) : SV_TARGET
{
    float4 color = src[uint2(floor(pos.xy))];
    return color;
}
