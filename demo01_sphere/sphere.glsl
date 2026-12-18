#define MAX_MARCHING_STEPS 255
#define MIN_DIST 0.0
#define MAX_DIST 100.0
#define PRECISION 0.001

struct Surface {
    float sd;
    vec3 col;
    bool lit;
};

Surface sdSphere(vec3 pos, float r, vec3 col, bool lit)
{
    float d = length(pos) - r;
    return Surface(d, col, lit);
}

Surface sdFloor(vec3 pos, vec3 col, bool lit)
{
    float d = pos.y + 1.;
    return Surface(d, col, lit);
}

Surface minWithAttr(Surface obj1, Surface obj2)
{
    if (obj2.sd < obj1.sd) {
        return obj2;
    }
    return obj1;
}

Surface sdScene(vec3 pos)
{
    Surface sphere = sdSphere(pos, 1., vec3(1.), true);

    vec3 floorColor = mix(vec3(0.6), vec3(0.8), mod(floor(pos.x) + floor(pos.z), 2.0));
    Surface floor = sdFloor(pos, floorColor, false);

    return minWithAttr(sphere, floor);
}

Surface rayMarch(vec3 ro, vec3 rd, float start, float end)
{
    float depth = start;
    Surface co; // cloest object

    for (int i = 0; i < MAX_MARCHING_STEPS; i++) {
        vec3 p = ro + depth * rd;
        co = sdScene(p);
        depth += co.sd;
        if (co.sd < PRECISION || depth > end) {
            break;
        }
    }

    co.sd = depth;

    return co;
}

vec3 calcNormal(vec3 p) {
    vec2 e = vec2(1.0, -1.0) * 0.0005; // epsilon
    return normalize(
        e.xyy * sdScene(p + e.xyy).sd +
        e.yyx * sdScene(p + e.yyx).sd +
        e.yxy * sdScene(p + e.yxy).sd +
        e.xxx * sdScene(p + e.xxx).sd);
}

void mainImage( out vec4 fragColor, in vec2 fragCoord )
{
    // Normalized pixel coordinates (from -0.5 to 0.5)
    vec2 uv = (fragCoord - 0.5 * iResolution.xy) / iResolution.y;
    vec3 backgroundColor = vec3(136., 198., 252.) / 255.;
    
    vec3 ro = vec3(0., 0., 5.);
    vec3 rd = normalize(vec3(uv, -1.));

    Surface co = rayMarch(ro, rd, MIN_DIST, MAX_DIST); // cloest object

    vec3 col = vec3(0.5);
    if (co.sd > MAX_DIST) {
        col = backgroundColor;
    } else {
        vec3 pos = ro + co.sd * rd;
        vec3 normal = calcNormal(pos);
        vec3 lightPosition = vec3(2., 2., 4.);
        vec3 lightDirection = normalize(pos - lightPosition);

        float diffuse = clamp(dot(normal, -lightDirection), 0., 1.);

        col = vec3(diffuse) * co.col;
        col = co.lit ? vec3(diffuse) * co.col : co.col;

        vec3 newRayOrigin = pos + normal * PRECISION * 2.;
        float shadowRayLength = rayMarch(newRayOrigin, -lightDirection, MIN_DIST, MAX_DIST).sd;
        if (shadowRayLength < length(newRayOrigin - lightPosition)) {
            col *= 0.4;
        }
    }

    // Output to screen
    fragColor = vec4(col,1.0);
}
