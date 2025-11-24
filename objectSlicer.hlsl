Texture2D src : register(t0);
SamplerState samplerState : register(s0);
cbuffer constant0 : register(b0) {
    float sliceAngle;           // スライス方向（ラジアン）
    float shiftAmount;          // スライス移動量
    float shiftAmountTimes;     // スライス移動量倍率
    float shiftBias;            // -1, 0, 0.5, 1 など
    float sliceCount;           // 分割数
    float sliceWidthRandom;     // 幅ランダム化フラグ
    float sliceWidth;           // スライス幅
    float fadeEnable;           // フェード有効フラグ
    float colorEnable;          // 色付け有効フラグ
    float colorR;
    float colorG;
    float colorB;
    float randSeed;             // 外部乱数シード
}

float rand(float2 co, float seed) {
    return frac(sin(dot(co + seed, float2(12.9898,78.233))) * 43758.5453);
}

float4 objectSlicer(float4 pos : SV_Position, float2 uv : TEXCOORD0) : SV_TARGET
{
    uint width, height;
    src.GetDimensions(width, height);
    // 色ターゲット（0..1）
    float3 targetColor = float3(colorR, colorG, colorB) / 255.0;

    // テクスチャサイズ（ピクセル）
    float2 texSize = float2((float)width, (float)height);

    // スライス方向ベクトル（ピクセル空間での正規化）
    float2 sliceDirPx = float2(cos(sliceAngle), sin(sliceAngle));
    sliceDirPx = normalize(sliceDirPx);

    // UV をピクセル座標に変換してからスライス軸に射影してスライス位置を求める
    // 中心 (0.5,0.5) を回転/射影の原点とする
    float2 px = uv * texSize;
    float2 centerPx = texSize * 0.5;
    float2 relPx = px - centerPx;
    // 中心からエッジまでの正の方向への最大射影長（ピクセル単位）
    float halfProjMax = dot(centerPx, abs(sliceDirPx));
    // relPx の射影は [-halfProjMax, +halfProjMax] の範囲にある。
    // これを 0..1 にマッピングして中心が 0.5 になるようにする
    float proj = (halfProjMax > 0.0) ? (dot(relPx, sliceDirPx) / (2.0 * halfProjMax) + 0.5) : 0.5;
    float slicePosF = proj * sliceCount; // スライス単位での位置
    float sliceIndex = floor(slicePosF);
    float fracPos = frac(slicePosF); // スライス内位置 0..1

    // 基本スライス幅（スライス1つ分の長さ）
    float baseSliceSize = 1.0 / max(1.0, sliceCount);

    // sliceWidth の解釈:
    // - -100 -> スライス幅 0
    // - 0 -> デフォルト幅 (baseSliceSize)
    // - >0 -> baseSliceSize を増やす（太くする）
    float effWidth = 0.0;
    if (sliceWidth <= -99.9) {
        effWidth = 0.0;
    } else {
        effWidth = baseSliceSize * (1.0 + sliceWidth);
        if (sliceWidth == 0.0) effWidth = baseSliceSize;
    }

    // 幅ランダム化
    if (sliceWidthRandom >= 0.5 && effWidth > 0.0) {
        float wrand = rand(float2(sliceIndex * 7.3, sliceIndex * 13.7), randSeed);
        // 0.5..1.5 の範囲に振る（ゼロにならないようにする）
        float factor = lerp(0.5, 1.5, wrand);
        effWidth *= factor;
    }

    // スライス幅が極小なら何もしない
    if (effWidth <= 1e-6) {
        return src.Sample(samplerState, uv);
    }

    // 方向決定: shiftBias=-1 -> 0.0 (負のみ), 0 -> 0.5, 1 -> 1.0 (正のみ)
    // randが0.0..1.0を返すので、-1..1 を 0..1 にする
    float posProb = saturate(0.5 + shiftBias * 0.5);
    float rdir = rand(float2(sliceIndex, sliceIndex * 1.37), randSeed);
    float dirSign = (rdir < posProb) ? 1.0 : -1.0;

    // スライス毎のランダム倍率
    float rmag = rand(float2(sliceIndex * 2.13, sliceIndex * 3.77), randSeed);
    // shiftAmount と shiftAmountTimes を組み合わせて最終移動量（ピクセル単位と想定）
    float shiftPixels = shiftAmount * shiftAmountTimes * lerp(0.5, 1.0, rmag);

    // ピクセル空間での垂直方向ベクトルを作り、ピクセル単位のシフト量をUVに戻す
    // 90度回転 (反時計回り): (x,y) -> (-y, x)
    float2 perpPx = float2(-sliceDirPx.y, sliceDirPx.x);
    // perpPx / texSize でUV空間への変換（要素ごとの除算）
    float2 shiftUV = (perpPx / texSize) * dirSign * shiftPixels;

    float2 shiftedUV = uv + shiftUV;
    shiftedUV = clamp(shiftedUV, 0.0, 1.0);

    float4 col = src.Sample(samplerState, shiftedUV);

    // 色付け：移動量（shiftUV）の大きさに応じて色付け強度を決める
    //　shiftUV が小さいほど色を付けない（強度 0）
    if (colorEnable > 0.5) {
        // shiftUV の絶対値のうち大きい方を採用（x または y 軸での最大シフト）
        float shiftMag = max(abs(shiftUV.x), abs(shiftUV.y));
        // shiftMag を 0..1 にマッピングして滑らかに増加させる
        // TODO: 0.7はマジックナンバー。あとで色変化感度のようなパラメータで調整できるようにする。(1.0-色変化感度)
        float tcol = smoothstep(0.0, 0.7, shiftMag);
        // テクスチャのアルファで色付けの影響を抑える
        tcol *= col.a;
        // 最終的に元色とターゲット色を補間
        col.rgb = lerp(col.rgb, targetColor, tcol);
    }

    // フェード：移動量（shiftUV）の大きさに応じてアルファを下げる
    if (fadeEnable > 0.5) {
        // フェード：移動量（shiftUV）の大きさに応じてアルファを下げる
        float shiftMag = max(abs(shiftUV.x), abs(shiftUV.y));
        // shiftMag を 0..1 にマッピングして滑らかに減少させる
        // TODO: 0.7はマジックナンバー。あとで透明度変化感度のようなパラメータで調整できるようにする。(1.0-透明度変化感度)
        float tfade = smoothstep(0.0, 0.7, shiftMag);
        // テクスチャのアルファでフェードの影響を抑える
        col = lerp(col, 0.0, tfade);
    }

    return col;
}
