# src.html + the rules (docs/redesign/reference/core.js, unchanged) + game.js + texts from the app's catalog -> index.html
import json,os,re
os.chdir(os.path.dirname(os.path.abspath(__file__)))
R='../../'
cat=json.load(open(R+'BoomOrBonus/Localizable.xcstrings'))['strings']
game=open('game.js').read()
LANGS=['ja','en','ru','zh-Hant','zh-Hans','de','fr','es','pt-BR','ko']
def tr(k,l):
    e=cat[k].get('localizations',{}).get(l,{}); x=e.get('stringUnit',{}).get('value')
    if 'variations' in e: x={f:v['stringUnit']['value'] for f,v in e['variations']['plural'].items()}
    if x is None:
        if l!='zh-Hant': raise SystemExit(f'no {l} for {k!r}')
        x=k
    return x
def src(name): return open(R+'BoomOrBonus/Game/'+name).read()
disp=src('RulesDisplay.swift')
def names(block,prop):
    b=disp[disp.index('extension '+block):]; b=b[b.index('var '+prop):]; b=b[:b.index('\n    }\n')]
    return dict(re.findall(r'case \.(\w+): return String\(localized: "(.*?)"\)',b))
bn,bd,md,sd=names('BlessingID','displayName'),names('BlessingID','displayDescription'),names('ModID','displayDescription'),names('BossID','displayDescription')
g=open(R+'BoomOrBonus/Game/GutDisplay.swift').read(); gt=dict((a+b,c) for a,b,c in re.findall(r'case \(\.(\w+), \.(\w+)\): return String\(localized: "(.*?)"\)',g[:g.index('var line')]))
OWN={ # only on the web page, in the order of LANGS
'getApp':['アプリで毎日遊ぶ（無料）','Play daily in the free app','Играть каждый день: приложение бесплатно','用 App 每天玩（免費）','用 App 每天玩（免费）','Täglich spielen: App gratis','Jouer chaque jour : app gratuite','Juega cada día: app gratis','Jogue todo dia: app grátis','앱에서 매일 플레이 (무료)'],
'friendStage':['このステージの友だち','Your friend on this stage','Друг на этом этапе','朋友在這關','朋友在这关','Dein Freund auf dieser Stufe','Ton ami à ce niveau','Tu amigo en esta fase','Seu amigo nesta fase','이 스테이지의 친구'],
'friendNone':['ここまで来ていない','did not get here','не дошёл сюда','沒打到這裡','没打到这里','kam nicht so weit','n’est pas arrivé ici','no llegó hasta aquí','não chegou até aqui','여기까지 못 옴'],
'you':['あなた','You','Вы','你','你','Du','Toi','Tú','Você','나'],'friend':['友だち','Friend','Друг','朋友','朋友','Freund','Ami','Amigo','Amigo','친구'],
'invited':['友だちから挑戦が届きました','A friend has challenged you','Друг бросает вам вызов','朋友向你下戰帖','朋友向你下战书','Du wurdest herausgefordert','Un ami te défie','Un amigo te ha retado','Um amigo desafiou você','친구가 도전장을 보냈어요'],
'yourTurn':['次は、あなたの番','Your turn','Теперь ваша очередь','換你了','换你了','Du bist dran','À toi de jouer','Te toca','Sua vez','이제 네 차례'],
'scoreLine':['%lldステージクリア　合計 %@点','%lld stages cleared, %@ points','Этапов: %lld, очков: %@','過了 %lld 關，共 %@ 分','过了 %lld 关，共 %@ 分','%lld Stufen geschafft, %@ Punkte','%lld niveaux réussis, %@ points','%lld fases superadas, %@ puntos','%lld fases vencidas, %@ pontos','%lld스테이지 클리어, 총 %@점'],
'clears':['%lldステージクリア','%lld cleared','этапов: %lld','過了 %lld 關','过了 %lld 关','%lld geschafft','%lld réussis','%lld superadas','%lld vencidas','%lld스테이지 클리어'],
'sameCards':['同じカード、同じルール。勝負は1回だけ。','Same cards, same rules. One try counts.','Те же карты, те же правила. Одна попытка.','同一副牌、同樣規則，只算一次。','同一副牌、同样规则，只算一次。','Gleiche Karten, gleiche Regeln. Ein Versuch zählt.','Mêmes cartes, mêmes règles. Un seul essai compte.','Mismas cartas, mismas reglas. Solo cuenta un intento.','Mesmas cartas, mesmas regras. Só vale uma tentativa.','같은 카드, 같은 규칙. 승부는 단 한 번.'],
'beat':['先のステージまで行ったほうが勝ち。同じなら点数で決まります。','Whoever gets further wins; points break a tie.','Побеждает тот, кто прошёл дальше; при равенстве решают очки.','走得比較遠的人贏，一樣遠就比分數。','走得更远的人赢，一样远就比分数。','Wer weiter kommt, gewinnt; bei Gleichstand zählen die Punkte.','Celui qui va le plus loin gagne ; à égalité, les points décident.','Gana quien llegue más lejos; si empatan, deciden los puntos.','Vence quem for mais longe; no empate, os pontos decidem.','더 멀리 간 쪽이 승리, 같으면 점수로 결정돼요.'],
'accept':['受けて立つ','Accept','Принять вызов','接受挑戰','接受挑战','Annehmen','Relever le défi','Aceptar','Aceitar','받아들이기'],
'won':['友だちに勝った！','You beat your friend!','Вы победили друга!','你贏了朋友！','你赢了朋友！','Du hast gewonnen!','Tu as battu ton ami !','¡Ganaste a tu amigo!','Você venceu seu amigo!','친구를 이겼어요!'],
'lost':['友だちの勝ち','Your friend wins','Друг победил','朋友贏了','朋友赢了','Dein Freund gewinnt','Ton ami gagne','Gana tu amigo','Seu amigo venceu','친구의 승리'],
'draw':['引き分け！','A draw!','Ничья!','平手！','平手！','Unentschieden!','Égalité !','¡Empate!','Empate!','무승부!'],
'appNote':['アプリには、毎日の順位表、連続記録、ウィジェットがあります。','The app adds a daily ranking, your streak and a widget.','В приложении есть таблица дня, серия дней и виджет.','App 裡有每日排行榜、連續天數和小工具。','App 里有每日排行榜、连续天数和小组件。','In der App: Tages-Bestenliste, deine Serie und ein Widget.','Dans l’app : classement du jour, ta série et un widget.','En la app: clasificación diaria, tu racha y un widget.','No app: ranking diário, sua sequência e um widget.','앱에는 매일 순위표, 연속 기록, 위젯이 있어요.'],
'rematch':['新しいカードで次の勝負','Next duel, new cards','Новый поединок, новые карты','換一副牌，再戰一場','换一副牌，再战一场','Nächstes Duell, neue Karten','Nouveau duel, nouvelles cartes','Otro duelo, cartas nuevas','Novo duelo, novas cartas','새 카드로 다음 승부'],
'reply':['結果を送り返す','Send your result back','Отправить результат другу','把結果傳回去','把结果传回去','Ergebnis zurückschicken','Renvoyer ton résultat','Enviar tu resultado','Enviar seu resultado','결과 답장 보내기'],
'practice':['別のカードで練習する','Practise with other cards','Потренироваться на других картах','換一副牌練習','换一副牌练习','Mit anderen Karten üben','S’entraîner avec d’autres cartes','Practicar con otras cartas','Treinar com outras cartas','다른 카드로 연습하기'],
'replyText':['挑戦、受けたよ。%lldステージクリア、%@点！','Challenge accepted: %lld stages cleared, %@ points!','Вызов принят! Этапов: %lld, очков: %@.','戰帖我接了：過了 %lld 關，%@ 分！','战书我接了：过了 %lld 关，%@ 分！','Herausforderung angenommen: %lld Stufen geschafft, %@ Punkte!','Défi relevé : %lld niveaux réussis, %@ points !','¡Reto aceptado! %lld fases superadas, %@ puntos.','Desafio aceito! %lld fases vencidas, %@ pontos.','도전 받았어: %lld스테이지 클리어, %@점!'],
'copied':['コピーしました。友だちに貼って送れます。','Copied. Paste it to your friend.','Скопировано. Отправьте другу.','已複製，貼給朋友吧。','已复制，贴给朋友吧。','Kopiert. Schick es deinem Freund.','Copié. Envoie-le à ton ami.','Copiado. Envíaselo a tu amigo.','Copiado. Envie para seu amigo.','복사했어요. 친구에게 붙여 넣어 보내세요.'],
}
used=set(re.findall(r"'([^'\n]*)'",game))
keys=[k for k in cat if k in used and k]
T={}
for i,l in enumerate(LANGS):
    t={k:tr(k,l) for k in keys}; t.update({k:v[i] for k,v in OWN.items()})
    T[l]={'t':t,'n':{'bless':{k:[tr(bn[k],l),tr(bd[k],l)] for k in bn},'mod':{k:tr(v,l) for k,v in md.items()},'boss':{k:tr(v,l) for k,v in sd.items()},
      'type':[[tr(gt[s+u],l) for u in ('low','mid','high')] for s in ('careful','balanced','bold')]}}
for k in re.findall(r"T\('([^']+)'",game):
    if k not in T['ja']['t']: raise SystemExit('text without a key: '+k)
p=open('src.html').read().replace('/*TEXT*/','const TEXT='+json.dumps(T,ensure_ascii=False,separators=(',',':'))+';').replace('/*CORE*/',open(R+'docs/redesign/reference/core.js').read()).replace('/*GAME*/',game)
# One page per language (same game): chat apps and search engines read the title, text and picture of the folder in the link.
HEADS={ # title, description
'ja':['INTUITION++｜2枚から1枚を選ぶ直感カードゲーム','この1手、まねできる？毎日変わる同じカードで、友だちと勝負。ダウンロードなしで、すぐ遊べます。'],
'en':['INTUITION++ | A card game for your gut','Would you take this pick? Two cards, one choice, the same deck for everyone every day. Play now, no download.'],
'ru':['INTUITION++ | Карточная игра на интуицию','Рискнёте так же? Две карты, один выбор, каждый день одна колода на всех. Играйте сразу, без установки.'],
'zh-Hant':['INTUITION++｜二選一的直覺卡牌遊戲','這一手，你敢跟嗎？每天一副新牌，所有人都一樣。不用下載，馬上就能玩。'],
'zh-Hans':['INTUITION++｜二选一的直觉卡牌游戏','这一手，你敢跟吗？每天一副新牌，所有人都一样。不用下载，马上就能玩。'],
'de':['INTUITION++ | Kartenspiel für dein Bauchgefühl', 'Würdest du diese Karte nehmen? Zwei Karten, eine Wahl, jeden Tag dasselbe Deck für alle. Sofort spielen, ohne Download.'],
'fr':['INTUITION++ | Jeu de cartes et d’instinct', 'Tu prendrais cette carte ? Deux cartes, un choix, chaque jour le même paquet pour tous. Joue tout de suite, sans téléchargement.'],
'es':['INTUITION++ | Juego de cartas e intuición', '¿Elegirías esta carta? Dos cartas, una elección y cada día el mismo mazo para todos. Juega ya, sin descargar nada.'],
'pt-BR':['INTUITION++ | Jogo de cartas e intuição', 'Você pegaria esta carta? Duas cartas, uma escolha e todo dia o mesmo baralho para todos. Jogue agora, sem baixar nada.'],
'ko':['INTUITION++ | 직감 카드 게임', '너라면 이 카드를 고를래? 두 장 중 한 장, 매일 모두가 같은 덱. 다운로드 없이 바로 플레이하세요.']}
SITE='https://changch223.github.io/intuition/'
alt=''.join(f'<link rel="alternate" hreflang="{l}" href="{SITE}{l}/">' for l in LANGS)+f'<link rel="alternate" hreflang="x-default" href="{SITE}">'
def page(l,here,up):
    t,d=HEADS[l]
    return p.replace('__LANG__',l).replace('__HERE__',here).replace('__UP__',up).replace('__TITLE__',t).replace('__DESC__',d).replace('<!--ALT-->',alt)
open('index.html','w').write(page('en','','').replace('data-page="en"','data-page=""'))
for l in LANGS: os.makedirs(l,exist_ok=True); open(l+'/index.html','w').write(page(l,l+'/','../'))
print(len(keys),'app texts,',len(p)//1024,'KB x',1+len(LANGS))
