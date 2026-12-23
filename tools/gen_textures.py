import numpy as np
from PIL import Image, ImageFilter
rng = np.random.default_rng(7)
N = 512
yy, xx = np.mgrid[0:N, 0:N]
u = (xx - N/2) / (N/2)
v = (yy - N/2) / (N/2)

def smooth_noise(size, scale, seed):
    r = np.random.default_rng(seed)
    small = r.random((scale, scale)).astype(np.float32)
    im = Image.fromarray((small*255).astype(np.uint8)).resize((size, size), Image.BICUBIC)
    return np.asarray(im, dtype=np.float32)/255.0

def blob(ax, ay, seed, lobes=9, wob=0.28, cx=0.0, cy=0.0):
    r = np.random.default_rng(seed)
    uu = (u - cx)/ax; vv = (v - cy)/ay
    d = np.sqrt(uu**2 + vv**2)
    th = np.arctan2(vv, uu)
    rad = 1.0
    for k in range(2, 2+lobes):
        rad += (wob/k) * np.sin(k*th + r.random()*6.28) * r.random()*2
    return d, rad

def blood_rgba(mask_soft, seed):
    n1 = smooth_noise(N, 12, seed); n2 = smooth_noise(N, 48, seed+1)
    edge = np.clip(1.0 - mask_soft, 0, 1)
    base = np.array([0.30, 0.01, 0.01])
    dark = np.array([0.12, 0.0, 0.0])
    t = np.clip(0.35 + 0.5*n1 + 0.3*n2 - 0.0, 0, 1)[..., None]
    col = dark*(1-t) + base*t
    col = col * (1.0 - 0.45*np.clip(edge*3.0,0,1)[..., None]) + 0.0
    # glossy lighter patch
    hl = np.clip(smooth_noise(N, 6, seed+2) - 0.6, 0, 1)[..., None] * 0.5
    col = np.clip(col + hl*np.array([0.35, 0.03, 0.03]), 0, 1)
    a = np.clip(mask_soft*1.0, 0, 1)
    return np.dstack([col, a])

def save(arr, name):
    Image.fromarray((np.clip(arr,0,1)*255).astype(np.uint8), 'RGBA').save(name)

# --- Pool
d, rad = blob(0.72, 0.62, 3)
mask = np.clip((rad - d)/0.07, 0, 1)
# satellite droplets
for i in range(26):
    ang = rng.random()*6.28; dist = 0.78 + rng.random()*0.2
    cx, cy = np.cos(ang)*dist, np.sin(ang)*dist
    rr = 0.012 + rng.random()*0.03
    dd = np.sqrt((u-cx)**2 + (v-cy)**2)
    mask = np.maximum(mask, np.clip((rr - dd)/0.008, 0, 1))
# fringe tendrils
n = smooth_noise(N, 20, 11)
mask = np.clip(mask + np.clip(n-0.72,0,1)*np.clip(1.2-d,0,1)*2.0*(d<1.0), 0, 1)
save(blood_rgba(mask, 21), 'assets/textures/tex_blood_pool.png')

# --- Smear (elongated, tapered, streaky)
sx = (u*0.5+0.5); 
taper = np.clip(1.0 - np.abs(v)/(0.30*(1.0 - 0.55*sx) + 0.04), 0, 1)
streak = 0.7 + 0.5*smooth_noise(N, 40, 5)
wob = 0.05*np.sin(u*7.0 + 1.3)
tp = np.clip(1.0 - np.abs(v - wob)/(0.30*(1.0 - 0.55*sx) + 0.04), 0, 1)
m = np.clip(tp*streak*3.0, 0, 1) * np.clip((0.97-np.abs(u))/0.08, 0, 1)
save(blood_rgba(m, 33), 'assets/textures/tex_blood_smear.png')

# --- Plastic wrap (wrinkles + blood stains), RGBA
w1 = smooth_noise(N, 10, 41); w2 = smooth_noise(N, 28, 42)
wr = np.abs(np.sin((w1*9.0 + w2*3.0)*3.14159))
ridge = np.clip(1.0 - wr*3.0, 0, 1)
alpha = 0.16 + 0.55*ridge
col = np.dstack([0.86 + 0.1*ridge, 0.9 + 0.08*ridge, 0.92 + 0.08*ridge])
stain = np.clip((smooth_noise(N, 7, 51) - 0.62)*5.0, 0, 1)
bc = np.array([0.28, 0.02, 0.02])
col = col*(1-stain[...,None]) + bc*stain[...,None]
alpha = np.clip(alpha*(1-stain) + 0.88*stain, 0, 1)
save(np.dstack([col, alpha]), 'assets/textures/tex_plastic_wrap.png')
print('ok')