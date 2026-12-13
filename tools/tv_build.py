#!/usr/bin/env python3
"""「토크버스 필수 회화」 밑글 — data/newdlg/TV/tv_0N.json 을 만든다(원고는 이 파일 안, 사용자 2026-12-14 확정·검수 반영).
  python3 tools/tv_build.py
줄 꼴: 화자|중국어|병음|한국어 뜻|영어 뜻|감정.  A = 학습자({name}). 앱 편 파일은 tools/tv_to_app.py 가 만든다."""
import json
from pathlib import Path
OUT = Path(__file__).resolve().parents[1] / 'data/newdlg/TV'
SERIES = '토크버스 필수 회화'
EP = [
 dict(id='tv_01', title='숫자 외우기 필수 다이얼로그 · 번호 좀 주세요', scene='카페 계산대. 손님들이 직원 小雨에게 전화번호를 묻는다.', register='polite',
  goal='숫자 一~十, 두 잔은 两杯, 전화번호의 1은 幺(yāo)',
  speakers={'A': '{name}', 'B': '小雨', 'C': '顾客1', 'D': '顾客2'},
  keys=[('幺', 'yāo', '(번호를 읽을 때) 1', '전화번호·방 번호에서 一 대신'), ('两杯', 'liǎng bēi', '두 잔', '개수를 셀 때 2는 二이 아니라 两'), ('手机号', 'shǒujī hào', '휴대폰 번호', '번호를 묻거나 알려 줄 때')],
  lines='''C|一杯美式。还有，能给我你的手机号吗？|Yì bēi měishì. Hái yǒu, néng gěi wǒ nǐ de shǒujī hào ma?|아메리카노 한 잔요. 그리고 휴대폰 번호 좀 줄 수 있어요?|One americano. Also, could I get your phone number?|teasing
B|可以啊，幺幺零。下一位！|Kěyǐ a, yāo yāo líng. Xià yí wèi!|그럼요, 110이에요. 다음 분!|Sure, it's 110. Next!|teasing
D|两杯拿铁。我想要一个真的号码。|Liǎng bēi nátiě. Wǒ xiǎng yào yí ge zhēn de hàomǎ.|라떼 두 잔요. 저는 진짜 번호를 받고 싶어요.|Two lattes. I'd like a real number.|neutral
B|好的，您的号码是三号。|Hǎo de, nín de hàomǎ shì sān hào.|네, 손님 번호는 3번이에요.|Sure, your number is number three.|teasing
D|三号？怎么这么短？|Sān hào? Zěnme zhème duǎn?|3번요? 왜 이렇게 짧아요?|Number three? Why is it so short?|surprised
B|这是取餐号。三号，请在那边等。|Zhè shì qǔcān hào. Sān hào, qǐng zài nàbiān děng.|픽업 번호예요. 3번 손님, 저쪽에서 기다리세요.|It's your pickup number. Number three, please wait over there.|neutral
A|你好，我的卡盖满了。|Nǐ hǎo, wǒ de kǎ gài mǎn le.|안녕하세요, 제 카드 도장 다 찼어요.|Hi, my stamp card is full.|cheerful
B|我看看。一、二、三、四、五、六、七、八、九、十！十个章，送您一杯。|Wǒ kànkan. Yī, èr, sān, sì, wǔ, liù, qī, bā, jiǔ, shí! Shí ge zhāng, sòng nín yì bēi.|볼게요. 하나, 둘, 셋, 넷, 다섯, 여섯, 일곱, 여덟, 아홉, 열! 도장 열 개네요. 한 잔 드릴게요.|Let me see. One, two, three, four, five, six, seven, eight, nine, ten! Ten stamps. One drink is on us.|cheerful
A|哇，谢谢！那我要一杯草莓汁。|Wā, xièxie! Nà wǒ yào yì bēi cǎoméi zhī.|와, 감사합니다! 그럼 딸기 주스 한 잔 주세요.|Wow, thanks! Then I'll have a strawberry juice.|cheerful
B|可以帮您积分，您的手机号是多少？|Kěyǐ bāng nín jīfēn, nín de shǒujī hào shì duōshao?|적립해 드릴게요. 휴대폰 번호가 어떻게 되세요?|I can add your points. What's your phone number?|neutral
A|幺三八，幺二三四，五六七八。|Yāo sān bā, yāo èr sān sì, wǔ liù qī bā.|138, 1234, 5678이에요.|138-1234-5678.|neutral
B|好了。我的号码也给你：幺八六，八七六五，四三二幺。|Hǎo le. Wǒ de hàomǎ yě gěi nǐ: yāo bā liù, bā qī liù wǔ, sì sān èr yāo.|됐어요. 제 번호도 줄게요. 186, 8765, 4321.|Done. Here's my number, too: 186-8765-4321.|shy
A|啊？真的吗？|Á? Zhēn de ma?|네? 정말요?|Huh? Really?|surprised
B|嗯。我十分钟后下班。|Ǹg. Wǒ shí fēnzhōng hòu xiàbān.|네. 저 십 분 뒤에 퇴근해요.|Yeah. I get off in ten minutes.|shy'''),
 dict(id='tv_02', title='시간 읽기 필수 다이얼로그 · 오 분만!', scene='저녁, 카페 앞에서 친구 小杰를 기다리는 학습자. 메시지로 주고받는다.', register='chat',
  goal='几点, 差十分六点, 一刻, 半, 2시는 两点',
  speakers={'A': '{name}', 'B': '小杰'},
  keys=[('几点', 'jǐ diǎn', '몇 시', '시간을 물을 때'), ('差十分六点', 'chà shí fēn liù diǎn', '여섯 시 십 분 전', '몇 분 전이라고 말할 때'), ('一刻', 'yí kè', '15분', '六点一刻 = 6시 15분'), ('两点', 'liǎng diǎn', '두 시', '2시는 二点이 아니라 两点')],
  lines='''A|小杰，我们晚上几点见？|Xiǎo Jié, wǒmen wǎnshang jǐ diǎn jiàn?|샤오제, 우리 저녁 몇 시에 만나?|Xiao Jie, what time are we meeting tonight?|neutral
B|六点吧，在咖啡店门口。|Liù diǎn ba, zài kāfēi diàn ménkǒu.|여섯 시에 보자. 카페 앞에서.|Let's say six, in front of the café.|neutral
A|我到了。现在差十分六点，你在哪儿？|Wǒ dào le. Xiànzài chà shí fēn liù diǎn, nǐ zài nǎr?|나 도착했어. 지금 여섯 시 십 분 전이야. 어디야?|I'm here. It's ten to six. Where are you?|neutral
B|对不起！我六点十分到。|Duìbuqǐ! Wǒ liù diǎn shí fēn dào.|미안! 여섯 시 십 분에 도착해.|Sorry! I'll be there at 6:10.|flustered
A|现在已经六点一刻了。|Xiànzài yǐjīng liù diǎn yí kè le.|지금 벌써 여섯 시 십오 분이야.|It's already a quarter past six.|annoyed
B|真对不起，六点半一定到。|Zhēn duìbuqǐ, liù diǎn bàn yídìng dào.|진짜 미안. 여섯 시 반에는 꼭 갈게.|I'm really sorry. I'll definitely be there by half past six.|flustered
A|现在七点了。我等了一个小时了。|Xiànzài qī diǎn le. Wǒ děng le yí ge xiǎoshí le.|지금 일곱 시야. 나 한 시간 기다렸어.|It's seven now. I've been waiting for an hour.|annoyed
B|马上到！八点！最晚九点。|Mǎshàng dào! Bā diǎn! Zuì wǎn jiǔ diǎn.|금방 가! 여덟 시! 늦어도 아홉 시.|Almost there! Eight! Nine at the latest.|flustered
A|九点、十点、十一点……快十二点了！|Jiǔ diǎn, shí diǎn, shíyī diǎn… kuài shí'èr diǎn le!|아홉 시, 열 시, 열한 시… 곧 열두 시야!|Nine, ten, eleven… it's almost twelve!|shout
B|再等五分钟！就五分钟！|Zài děng wǔ fēnzhōng! Jiù wǔ fēnzhōng!|오 분만 더 기다려! 딱 오 분만!|Five more minutes! Just five minutes!|flustered
A|咖啡店十点就关门了。说实话，你现在在哪儿？|Kāfēi diàn shí diǎn jiù guānmén le. Shuō shíhuà, nǐ xiànzài zài nǎr?|카페는 열 시에 벌써 문 닫았어. 솔직히 말해. 지금 어디야?|The café closed at ten. Be honest. Where are you right now?|annoyed
B|……其实我还在家。|…Qíshí wǒ hái zài jiā.|…사실 나 아직 집이야.|…Actually, I'm still at home.|flustered
A|什么？那你明天几点能来？|Shénme? Nà nǐ míngtiān jǐ diǎn néng lái?|뭐? 그럼 내일은 몇 시에 올 수 있어?|What? Then what time can you come tomorrow?|surprised
B|嗯……明天一点、两点、三点、四点、五点都可以！|Ǹg… míngtiān yī diǎn, liǎng diǎn, sān diǎn, sì diǎn, wǔ diǎn dōu kěyǐ!|음… 내일은 한 시, 두 시, 세 시, 네 시, 다섯 시 다 괜찮아!|Hmm… tomorrow one, two, three, four, five o'clock all work!|teasing
A|你太过分了！|Nǐ tài guòfèn le!|너 진짜 너무한다!|You're too much!|shout'''),
 dict(id='tv_03', title='요일 필수 다이얼로그 · 금요일에 만나요', scene='학습자가 친구 小美에게 지난번에 알게 된 남자를 언제 다시 만나는지 묻는다. 小美는 요일마다 회의가 있다.', register='casual',
  goal='星期一~星期六, 일요일은 星期七이 아니라 星期天, 两个会',
  speakers={'A': '{name}', 'B': '小美'},
  keys=[('星期几', 'xīngqī jǐ', '무슨 요일', '요일은 星期 뒤에 숫자를 붙인다'), ('星期天', 'xīngqītiān', '일요일', '星期七이라고 하지 않는다'), ('两个会', 'liǎng ge huì', '회의 두 개', '개수를 셀 때 2는 两')],
  lines='''A|小美，上次认识的那个男生，你什么时候再见他？星期一？|Xiǎo Měi, shàng cì rènshi de nàge nánshēng, nǐ shénme shíhou zài jiàn tā? Xīngqīyī?|샤오메이, 지난번에 알게 된 그 남자 언제 또 만나? 월요일?|Xiao Mei, that guy you met last time, when are you seeing him again? Monday?|neutral
B|星期一不行，我有一个会。|Xīngqīyī bùxíng, wǒ yǒu yí ge huì.|월요일은 안 돼. 회의가 하나 있어.|Monday's no good. I have a meeting.|neutral
A|那星期二呢？|Nà xīngqī'èr ne?|그럼 화요일은?|Then Tuesday?|neutral
B|星期二有两个会。|Xīngqī'èr yǒu liǎng ge huì.|화요일엔 회의가 두 개 있어.|On Tuesday I have two meetings.|neutral
A|星期三呢？|Xīngqīsān ne?|수요일은?|Wednesday?|neutral
B|星期三有三个会。|Xīngqīsān yǒu sān ge huì.|수요일엔 회의가 세 개 있어.|On Wednesday I have three meetings.|neutral
A|那星期四有四个会？|Nà xīngqīsì yǒu sì ge huì?|그럼 목요일엔 회의가 네 개야?|So on Thursday you have four meetings?|teasing
B|对！你怎么知道？|Duì! Nǐ zěnme zhīdào?|맞아! 어떻게 알았어?|Right! How did you know?|surprised
A|……那星期五有五个会吧？|…Nà xīngqīwǔ yǒu wǔ ge huì ba?|…그럼 금요일엔 회의가 다섯 개겠네?|…Then Friday must be five meetings?|annoyed
B|星期五没有会。我星期五见他。|Xīngqīwǔ méiyǒu huì. Wǒ xīngqīwǔ jiàn tā.|금요일엔 회의 없어. 금요일에 그 사람 만나.|No meetings on Friday. I'm seeing him on Friday.|cheerful
A|星期五？那星期六、星期七呢？|Xīngqīwǔ? Nà xīngqīliù, xīngqīqī ne?|금요일? 그럼 토요일, '星期七'는?|Friday? What about Saturday and "weekday seven"?|neutral
B|哈哈，没有星期七，是星期天！|Hāhā, méiyǒu xīngqīqī, shì xīngqītiān!|하하, 星期七는 없어. 星期天(일요일)이야!|Haha, there's no "weekday seven". It's xīngqītiān, Sunday!|teasing
A|对，星期天。可是为什么是星期五？你喜欢他吧？|Duì, xīngqītiān. Kěshì wèi shénme shì xīngqīwǔ? Nǐ xǐhuan tā ba?|맞다, 일요일. 근데 왜 금요일이야? 너 그 사람 좋아하지?|Right, Sunday. But why Friday? You like him, don't you?|teasing
B|嗯。星期五见了，星期六、星期天还可以再见啊。|Ǹg. Xīngqīwǔ jiàn le, xīngqīliù, xīngqītiān hái kěyǐ zài jiàn a.|응. 금요일에 만나면 토요일, 일요일에도 또 만날 수 있잖아.|Yeah. If we meet on Friday, we can meet again on Saturday and Sunday.|shy'''),
 dict(id='tv_04', title='돈 세기 필수 다이얼로그 · 십 달러요?', scene='길거리 노점. 중국 돈이 낯선 학습자와 사장님.', register='polite',
  goal='多少钱, 말할 때는 块·쓸 때는 元, 三块五, 找钱',
  speakers={'A': '{name}', 'B': '老板'},
  keys=[('多少钱', 'duōshao qián', '얼마예요', '값을 물을 때'), ('块', 'kuài', '위안(입말)', '말할 때는 块, 쓸 때는 元'), ('三块五', 'sān kuài wǔ', '3.5위안', '끝의 五는 5마오(0.5위안)'), ('找你八十', 'zhǎo nǐ bāshí', '80위안 거슬러 드려요', '거스름돈을 줄 때')],
  lines='''A|老板，煎饼多少钱？|Lǎobǎn, jiānbing duōshao qián?|사장님, 젠빙 얼마예요?|Excuse me, how much is the jianbing?|neutral
B|十块。|Shí kuài.|10콰이요.|Ten kuai.|neutral
A|十块……十美元？太贵了！|Shí kuài… shí měiyuán? Tài guì le!|10콰이… 10달러요? 너무 비싸요!|Ten kuai… ten dollars? That's too expensive!|surprised
B|哈哈，不是美元，是人民币。十块人民币，一美元多一点。|Hāhā, bú shì měiyuán, shì rénmínbì. Shí kuài rénmínbì, yì měiyuán duō yìdiǎn.|하하, 달러가 아니라 인민폐예요. 10콰이면 1달러 조금 넘어요.|Haha, not dollars, renminbi. Ten kuai is a little over one dollar.|teasing
A|一美元多？好便宜！那这个多少钱？|Yì měiyuán duō? Hǎo piányi! Nà zhège duōshao qián?|1달러 조금요? 정말 싸네요! 그럼 이건 얼마예요?|A bit over a dollar? So cheap! Then how much is this?|cheerful
B|烤串，两块一串。|Kǎochuàn, liǎng kuài yí chuàn.|꼬치는 한 개에 2콰이요.|Skewers are two kuai each.|neutral
A|可是这儿写的是“2元”。块和元不一样吗？|Kěshì zhèr xiě de shì "liǎng yuán". Kuài hé yuán bù yíyàng ma?|근데 여기엔 '2元'이라고 써 있는데요. 块랑 元은 달라요?|But it says "2 yuan" here. Aren't kuai and yuan different?|neutral
B|一样。说的时候说“块”，写的时候写“元”。|Yíyàng. Shuō de shíhou shuō "kuài", xiě de shíhou xiě "yuán".|같아요. 말할 때는 '块', 쓸 때는 '元'이에요.|Same thing. We say "kuai" and write "yuan".|neutral
A|那豆浆呢？|Nà dòujiāng ne?|그럼 두유는요?|And the soy milk?|neutral
B|豆浆三块五。|Dòujiāng sān kuài wǔ.|두유는 3.5콰이요.|Soy milk is three fifty.|neutral
A|三块五？这儿什么都便宜！来十串烤串！|Sān kuài wǔ? Zhèr shénme dōu piányi! Lái shí chuàn kǎochuàn!|3.5콰이요? 여긴 뭐든 다 싸네요! 꼬치 열 개 주세요!|Three fifty? Everything here is cheap! Ten skewers, please!|excited
B|十串？十串二十块。|Shí chuàn? Shí chuàn èrshí kuài.|열 개요? 열 개는 20콰이요.|Ten? Ten is twenty kuai.|surprised
A|二十块……贵吗？|Èrshí kuài… guì ma?|20콰이… 비싼 거예요?|Twenty kuai… is that expensive?|neutral
B|嗯……差不多三美元。|Ǹg… chàbuduō sān měiyuán.|음… 3달러쯤이요.|Hmm… about three dollars.|neutral
A|三美元！真便宜！给你一百块。|Sān měiyuán! Zhēn piányi! Gěi nǐ yìbǎi kuài.|3달러! 진짜 싸네요! 100콰이 여기요.|Three dollars! So cheap! Here's a hundred.|cheerful
B|好，找你八十。……你一个人吃十串？|Hǎo, zhǎo nǐ bāshí. …Nǐ yí ge rén chī shí chuàn?|네, 80콰이 거슬러 드려요. …열 개를 혼자 다 먹어요?|Okay, eighty back. …You're eating ten by yourself?|surprised'''),
 dict(id='tv_05', title='큰 숫자 필수 다이얼로그 · 천만요?', scene='부동산 중개소. 방을 구하러 온 학습자와 중개인.', register='polite',
  goal='千·万·十万·百万·千万·亿, 一万二, 两百',
  speakers={'A': '{name}', 'B': '中介'},
  keys=[('一万二', 'yíwàn èr', '1만 2천', '万 뒤의 二는 2천'), ('一千万', 'yìqiān wàn', '천만', '큰 숫자는 万 단위로 끊는다'), ('亿', 'yì', '억', '千万 다음 자리'), ('押一付三', 'yā yī fù sān', '보증금 한 달 + 석 달 치 선불', '중국에서 방을 빌릴 때 흔한 조건')],
  lines='''A|你好，我想租房子。|Nǐ hǎo, wǒ xiǎng zū fángzi.|안녕하세요, 방을 구하고 싶어요.|Hello, I'd like to rent a place.|neutral
B|欢迎。这套怎么样？一个月三千块。|Huānyíng. Zhè tào zěnmeyàng? Yí ge yuè sānqiān kuài.|어서 오세요. 이 집 어때요? 한 달에 3천 콰이예요.|Welcome. How about this one? Three thousand a month.|neutral
A|三千？行！水电费呢？|Sānqiān? Xíng! Shuǐdiàn fèi ne?|3천요? 좋아요! 수도·전기 요금은요?|Three thousand? Deal! What about utilities?|cheerful
B|水电费一个月两百左右。|Shuǐdiàn fèi yí ge yuè liǎngbǎi zuǒyòu.|수도·전기 요금은 한 달에 200쯤이에요.|Utilities are about two hundred a month.|neutral
A|不错。我现在就签。|Búcuò. Wǒ xiànzài jiù qiān.|괜찮네요. 지금 바로 계약할게요.|Not bad. I'll sign right now.|cheerful
B|行。押一付三，先交一万二。|Xíng. Yā yī fù sān, xiān jiāo yíwàn èr.|좋아요. 보증금 한 달에 석 달 치 선불이니까 먼저 1만 2천 내세요.|Okay. One month's deposit plus three months up front, so twelve thousand first.|neutral
A|一万二？我只有五千。|Yíwàn èr? Wǒ zhǐ yǒu wǔqiān.|1만 2천요? 저 5천밖에 없어요.|Twelve thousand? I only have five thousand.|surprised
B|那您买房吧。买了就不用交房租了。|Nà nín mǎi fáng ba. Mǎi le jiù búyòng jiāo fángzū le.|그럼 집을 사세요. 사면 월세를 안 내도 돼요.|Then buy a place. Once you buy, there's no rent to pay.|teasing
A|不用交房租？这么好？|Búyòng jiāo fángzū? Zhème hǎo?|월세를 안 내요? 그렇게 좋아요?|No rent? That good?|neutral
B|对，一千万就行。|Duì, yìqiān wàn jiù xíng.|네, 천만이면 돼요.|Yes, just ten million.|neutral
A|一……千万？个、十、百、千、万、十万、百万、千万……|Yì… qiān wàn? Gè, shí, bǎi, qiān, wàn, shíwàn, bǎiwàn, qiānwàn…|천… 만요? 일, 십, 백, 천, 만, 십만, 백만, 천만…|Ten… million? Ones, tens, hundreds, thousands, ten thousands, hundred thousands, millions, ten millions…|surprised
B|对，您数得真好。再往上就是亿了。|Duì, nín shǔ de zhēn hǎo. Zài wǎng shàng jiù shì yì le.|맞아요, 숫자 잘 세시네요. 그 위는 억이에요.|Right, you count well. One more step up is a hundred million.|teasing
A|那……有没有五十块一晚的房间？|Nà… yǒu méiyǒu wǔshí kuài yì wǎn de fángjiān?|그럼… 하룻밤에 50콰이짜리 방은 없어요?|Then… is there a room for fifty kuai a night?|flustered
B|有啊。网吧。|Yǒu a. Wǎngbā.|있죠. PC방이요.|Sure. An internet café.|teasing'''),
]
OUT.mkdir(parents=True, exist_ok=True)
for e in EP:
    turns = []
    for n, ln in enumerate(e.pop('lines').split('\n'), 1):
        sp, zh, py, ko, en, emo = ln.split('|')
        turns.append({'num': n, 'speaker': sp, 'zh': zh, 'pinyin': py, 'ko': ko, 'en': en, 'emotion': emo})
    e['keys'] = [{'zh': a, 'pinyin': b, 'ko': c, 'when': d} for a, b, c, d in e['keys']]
    out = {**e, 'level': 'L1', 'series': SERIES, 'by': 'claude 2026-12-14 (사용자 확정, 외부 검수 반영)', 'turns': turns}
    (OUT / f"{e['id']}.json").write_text(json.dumps(out, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(e['id'], len(turns))
