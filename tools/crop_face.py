from PIL import Image, ImageEnhance
import numpy as np
im = Image.open('assets/textures/tv_wanted_4.jpg').convert('RGB').crop((372, 320, 652, 735))
im = im.resize((280, 415))
im = ImageEnhance.Color(im).enhance(0.45)
im = ImageEnhance.Brightness(im).enhance(0.78)
a = np.asarray(im).astype(np.float32)
a = a*np.array([0.92, 0.98, 1.06])  # cold bluish tint
h, w = a.shape[:2]
yy, xx = np.mgrid[0:h, 0:w]
d = np.sqrt(((xx-w/2)/(w*0.5))**2 + ((yy-h*0.5)/(h*0.5))**2)
alpha = np.clip((1.0-d)/0.18, 0, 1)
out = np.dstack([np.clip(a,0,255), alpha*255]).astype(np.uint8)
Image.fromarray(out, 'RGBA').save('assets/textures/face_victim4.png')
print(out.shape)