# page.html + ルール(docs/redesign/reference/core.js をそのまま) + game.js + now.jpg -> index.html
import base64
p=open('page.html').read().replace('/*CORE*/',open('../redesign/reference/core.js').read()).replace('/*GAME*/',open('game.js').read())
p=p.replace('src="now.jpg"','src="data:image/jpeg;base64,'+base64.b64encode(open('now.jpg','rb').read()).decode()+'"')
open('index.html','w').write(p)
