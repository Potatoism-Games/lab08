t=open('template.html').read()
for k,f in [('LOGIC','logic.js'),('LEVELS','levels.js'),('PIXEL','pixel.js'),('UI','ui.js')]:
    t=t.replace('/*%s*/'%k, open(f).read())
open('index.html','w').write(t)
print(len(t))
