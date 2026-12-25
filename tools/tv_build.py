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
  speakers={'A': '{name}', 'B': '小雨', 'C': '志豪', 'D': '小周'},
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
A|幺三八，二六零九，五七……|Yāo sān bā, èr liù líng jiǔ, wǔ qī…|138, 2609, 57…|138-2609-57…|neutral
B|查到了。我的号码也给你：幺八六，四七三零，九二……后面的，等会儿告诉你。|Chádào le. Wǒ de hàomǎ yě gěi nǐ: yāo bā liù, sì qī sān líng, jiǔ èr… Hòumiàn de, děng huìr gàosu nǐ.|찾았어요. 제 번호도 줄게요. 186, 4730, 92… 나머지는 이따 알려 줄게요.|Found you. Here's my number, too: 186-4730-92… I'll tell you the rest later.|shy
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
  speakers={'A': '{name}', 'B': '国强'},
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
 dict(id='tv_05', level='L2', title='큰 숫자 필수 다이얼로그 · 천만요?', scene='부동산 중개소. 방을 구하러 온 학습자와 중개인.', register='polite',
  goal='千·万·十万·百万·千万·亿, 一万二, 两百',
  speakers={'A': '{name}', 'B': '小陈'},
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
 dict(id='tv_06', by='claude fable 2026-12-21 (외부 검수 반영, 사용자 확정 전)', title='성조 필수 다이얼로그 · 물만두요, 잠 말고요', scene='만둣집. 학습자가 친구 小美와 주문하는데, 성조가 틀릴 때마다 다른 말이 된다.', register='casual',
  goal='같은 소리도 성조가 다르면 다른 낱말: 水饺/睡觉, 汤/糖, 问/吻, 妈·麻·马·骂',
  speakers={'A': '{name}', 'B': '小美', 'C': '小芳'},
  keys=[('声调', 'shēngdiào', '성조', '소리의 높낮이. 1성~4성, 틀리면 다른 낱말이 된다'), ('水饺 / 睡觉', 'shuǐjiǎo / shuìjiào', '물만두 / 잠을 자다', '3성·3성과 4성·4성'), ('汤 / 糖', 'tāng / táng', '국 / 설탕', '1성과 2성'), ('问 / 吻', 'wèn / wěn', '묻다 / 입 맞추다', '4성과 3성')],
  lines='''C|欢迎光临！想吃点儿什么？|Huānyíng guānglín! Xiǎng chī diǎnr shénme?|어서 오세요! 뭐 드시겠어요?|Welcome! What would you like to eat?|cheerful
A|我想睡觉。|Wǒ xiǎng shuìjiào.|저는 자고 싶어요.|I want to sleep.|neutral
C|睡觉？这儿是饭馆，不能睡觉。|Shuìjiào? Zhèr shì fànguǎn, bù néng shuìjiào.|자요? 여긴 식당이라 못 자요.|Sleep? This is a restaurant. You can't sleep here.|surprised
B|哈哈，不是“睡觉”，是“水饺”！|Hāhā, bú shì "shuìjiào", shì "shuǐjiǎo"!|하하, '睡觉(자다)'가 아니라 '水饺(물만두)'야!|Haha, not "shuìjiào" (sleep), it's "shuǐjiǎo" (dumplings)!|teasing
A|对，水饺！再来一碗糖。|Duì, shuǐjiǎo! Zài lái yì wǎn táng.|맞아요, 물만두! 그리고 설탕 한 그릇 주세요.|Right, dumplings! And a bowl of sugar.|cheerful
C|一碗糖？太甜了吧！|Yì wǎn táng? Tài tián le ba!|설탕 한 그릇요? 너무 달 텐데요!|A bowl of sugar? That's way too sweet!|surprised
B|是“汤”，一声。汤是喝的，糖是吃的。|Shì "tāng", yī shēng. Tāng shì hē de, táng shì chī de.|'汤(국)'이야, 1성. 汤은 마시는 거고, 糖(설탕)은 먹는 거야.|It's "tāng" (soup), first tone. Tāng is for drinking, táng (sugar) is for eating.|amused
A|汤，汤。声调太难了！|Tāng, tāng. Shēngdiào tài nán le!|탕, 탕. 성조 너무 어려워!|Tāng, tāng. Tones are so hard!|annoyed
B|慢慢来。跟我说：妈、麻、马、骂。|Mànmàn lái. Gēn wǒ shuō: mā, má, mǎ, mà.|천천히 해. 따라 해 봐. 妈(엄마), 麻(삼), 马(말), 骂(욕하다).|Take it slow. Repeat after me: mā (mom), má (hemp), mǎ (horse), mà (scold).|gentle
A|妈、麻、马、骂。……小美，我可以吻你吗？|Mā, má, mǎ, mà. …Xiǎo Měi, wǒ kěyǐ wěn nǐ ma?|마, 마, 마, 마. …샤오메이, 너한테 입 맞춰도 돼?|Mā, má, mǎ, mà. …Xiao Mei, may I kiss you?|neutral
B|啊？你、你说什么？|Á? Nǐ, nǐ shuō shénme?|어? 너, 너 뭐라고 했어?|Huh? Wh-what did you say?|flustered
A|我想吻你一个问题。|Wǒ xiǎng wěn nǐ yí ge wèntí.|너한테 질문 하나 '입 맞추고' 싶어.|I want to "kiss" you a question.|neutral
B|……那是“问”，四声！问和吻不一样！|…Nà shì "wèn", sì shēng! Wèn hé wěn bù yíyàng!|…그건 '问(묻다)'이야, 4성! 问이랑 吻(입 맞추다)은 달라!|…That's "wèn" (ask), fourth tone! Wèn and wěn (kiss) are not the same!|shout
A|啊，对不起！那我可以问你吗？|À, duìbuqǐ! Nà wǒ kěyǐ wèn nǐ ma?|아, 미안! 그럼 물어봐도 돼?|Oh, sorry! Then may I ask you?|flustered
B|问吧。……其实，说错了也没关系。|Wèn ba. …Qíshí, shuō cuò le yě méi guānxi.|물어봐. …사실, 틀리게 말해도 괜찮아.|Go ahead. …Actually, it's okay if you say it wrong.|shy'''),
 dict(id='tv_07', by='claude fable 2026-12-21 (외부 검수 반영, 사용자 확정 전)', title='양사 필수 다이얼로그 · 친구 한 마리', scene='주말 벼룩시장. 뭐든 个로 세는 학습자를 좌판 주인이 하나하나 고쳐 준다.', register='polite',
  goal='세는 말은 물건마다 다르다: 一本书, 一条裤子, 一张桌子, 一只猫, 사람은 一个人',
  speakers={'A': '{name}', 'B': '志明'},
  keys=[('本', 'běn', '권', '책·공책을 셀 때: 一本书'), ('条', 'tiáo', '벌·줄기', '길고 가는 것: 一条裤子'), ('张', 'zhāng', '장·개', '넓고 평평한 것: 一张桌子, 一张票'), ('只', 'zhī', '마리', '작은 동물: 一只猫, 一只狗'), ('个', 'gè', '명·개', '사람과 그 밖의 많은 것: 一个人, 一个朋友')],
  lines='''A|老板，我要这个书。|Lǎobǎn, wǒ yào zhège shū.|사장님, 이 책(这个书) 주세요.|Excuse me, I'll take this book ("zhège shū").|neutral
B|书要说“本”。这本书，一本书。|Shū yào shuō "běn". Zhè běn shū, yì běn shū.|책은 '本'이라고 해야 해요. 这本书, 一本书(책 한 권).|For books you say "běn". Zhè běn shū, yì běn shū (one book).|neutral
A|一本书。那个裤子呢？|Yì běn shū. Nàge kùzi ne?|책 한 권. 저 바지(那个裤子)는요?|One book. What about those pants ("nàge kùzi")?|neutral
B|裤子用“条”。一条裤子。|Kùzi yòng "tiáo". Yì tiáo kùzi.|바지는 '条'예요. 一条裤子(바지 한 벌).|Pants take "tiáo". Yì tiáo kùzi (one pair of pants).|neutral
A|一条裤子。这个桌子多少钱？|Yì tiáo kùzi. Zhège zhuōzi duōshao qián?|바지 한 벌. 이 탁자(这个桌子)는 얼마예요?|One pair of pants. How much is this table ("zhège zhuōzi")?|neutral
B|桌子用“张”。一张桌子，五十块。|Zhuōzi yòng "zhāng". Yì zhāng zhuōzi, wǔshí kuài.|탁자는 '张'이에요. 一张桌子(탁자 하나), 50콰이요.|Tables take "zhāng". Yì zhāng zhuōzi (one table), fifty kuai.|neutral
A|一张桌子。那个猫也卖吗？|Yì zhāng zhuōzi. Nàge māo yě mài ma?|탁자 하나. 저 고양이(那个猫)도 팔아요?|One table. Is that cat ("nàge māo") for sale, too?|cheerful
B|猫用“只”，一只猫。它不卖，它是我的猫！|Māo yòng "zhī", yì zhī māo. Tā bú mài, tā shì wǒ de māo!|고양이는 '只', 一只猫(고양이 한 마리)예요. 얘는 안 팔아요, 제 고양이예요!|Cats take "zhī", yì zhī māo (one cat). It's not for sale. It's my cat!|surprised
A|本、条、张、只……那什么用“个”？|Běn, tiáo, zhāng, zhī… nà shénme yòng "gè"?|本, 条, 张, 只… 그럼 '个'는 뭐에 써요?|Běn, tiáo, zhāng, zhī… then what takes "gè"?|annoyed
B|人啊。一个人，两个人，一个朋友。|Rén a. Yí ge rén, liǎng ge rén, yí ge péngyou.|사람이죠. 一个人(한 명), 两个人(두 명), 一个朋友(친구 한 명).|People. Yí ge rén (one person), liǎng ge rén (two people), yí ge péngyou (one friend).|neutral
A|明白了！我买一本书、一条裤子、一张桌子。|Míngbai le! Wǒ mǎi yì běn shū, yì tiáo kùzi, yì zhāng zhuōzi.|알겠어요! 책 한 권, 바지 한 벌, 탁자 하나 살게요.|Got it! I'll buy one book, one pair of pants and one table.|cheerful
B|好。这么多东西，你一个人能拿吗？|Hǎo. Zhème duō dōngxi, nǐ yí ge rén néng ná ma?|좋아요. 이렇게 많은데 혼자서 들 수 있어요?|Okay. That's a lot. Can you carry it all by yourself?|worried
A|没问题，我有一只朋友。|Méi wèntí, wǒ yǒu yì zhī péngyou.|문제없어요, 저 친구 '한 마리' 있어요.|No problem. I have one friend ("yì zhī péngyou").|cheerful
B|又错了！朋友是“一个”！|Yòu cuò le! Péngyou shì "yí ge"!|또 틀렸네! 친구는 '一个'라니까요!|Wrong again! A friend is "yí ge"!|tsukkomi
A|没错。我的朋友是一只狗。|Méi cuò. Wǒ de péngyou shì yì zhī gǒu.|안 틀렸어요. 제 친구는 개 한 마리예요.|It's not wrong. My friend is a dog.|teasing
B|……狗能拿桌子吗？|…Gǒu néng ná zhuōzi ma?|…개가 탁자를 들 수 있어요?|…Can a dog carry a table?|tsukkomi'''),
 dict(id='tv_08', by='claude fable 2026-12-21 (외부 검수 반영, 사용자 확정 전)', level='L2', title='不와 没 필수 다이얼로그 · 안 먹어요? 아직 못 먹었어요!', scene='친구 小美의 집에 처음 놀러 간 학습자. 小美의 어머니가 이것저것 묻는데, 不와 没를 자꾸 바꿔 말한다.', register='polite',
  goal='不吃(안 먹는다)와 没吃(아직 안 먹었다), 有의 부정은 언제나 没有',
  speakers={'A': '{name}', 'B': '小美', 'C': '淑芬'},
  keys=[('不吃', 'bù chī', '안 먹는다', '먹기 싫거나 평소에 안 먹을 때: 我不吃辣'), ('没吃', 'méi chī', '(아직) 안 먹었다', '일어나지 않은 일: 我还没吃'), ('没有', 'méiyǒu', '없다', '有의 부정은 不有가 아니라 没有'), ('对象', 'duìxiàng', '사귀는 사람', '어른들이 자주 묻는 말: 你有对象吗？')],
  lines='''C|来，快坐！你吃饭了吗？|Lái, kuài zuò! Nǐ chī fàn le ma?|자, 어서 앉아! 밥은 먹었니?|Come, sit down! Have you eaten?|cheerful
A|阿姨好！我不吃。|Āyí hǎo! Wǒ bù chī.|안녕하세요, 아주머니! 저 안 먹어요.|Hello, Auntie! I won't eat.|neutral
C|不吃？你不喜欢我做的菜吗？|Bù chī? Nǐ bù xǐhuan wǒ zuò de cài ma?|안 먹어? 내가 만든 음식이 싫으니?|You won't eat? You don't like my cooking?|sad
B|你想说“没吃”吧？“不吃”是不想吃。|Nǐ xiǎng shuō "méi chī" ba? "Bù chī" shì bù xiǎng chī.|'没吃(안 먹었다)'라고 하려던 거지? '不吃'는 먹기 싫다는 말이야.|You meant "méi chī" (haven't eaten), right? "Bù chī" means you don't want to eat.|amused
A|啊，对！阿姨，我没吃，还没吃！|À, duì! Āyí, wǒ méi chī, hái méi chī!|아, 맞아! 아주머니, 저 안 먹었어요, 아직 안 먹었어요!|Oh, right! Auntie, I haven't eaten, not yet!|flustered
C|哈哈，没吃就好。你吃辣吗？|Hāhā, méi chī jiù hǎo. Nǐ chī là ma?|하하, 안 먹었으면 됐어. 매운 거 먹니?|Haha, good that you haven't. Do you eat spicy food?|amused
A|我没吃辣。|Wǒ méi chī là.|저 매운 거 안 먹었어요.|I haven't eaten spicy food.|neutral
B|这次要说“不吃辣”。平时不吃，用“不”。|Zhè cì yào shuō "bù chī là". Píngshí bù chī, yòng "bù".|이번엔 '不吃辣'라고 해야 해. 평소에 안 먹는 건 '不'를 써.|This time it's "bù chī là". For things you don't usually do, use "bù".|gentle
A|我不吃辣。不吃辣，没吃饭……明白了！|Wǒ bù chī là. Bù chī là, méi chī fàn… míngbai le!|저 매운 거 안 먹어요. 매운 건 안 먹고, 밥은 안 먹었고… 알았다!|I don't eat spicy food. Don't eat spicy, haven't eaten… got it!|cheerful
C|那你有对象吗？|Nà nǐ yǒu duìxiàng ma?|그럼 사귀는 사람은 있니?|So, are you seeing anyone?|teasing
A|不有。|Bù yǒu.|'안' 있어요.|I "not have".|neutral
B|没有“不有”！“有”只能说“没有”。|Méiyǒu "bù yǒu"! "Yǒu" zhǐ néng shuō "méiyǒu".|'不有'라는 말은 없어! '有'는 '没有'라고만 해.|There's no "bù yǒu"! With "yǒu" you can only say "méiyǒu".|tsukkomi
A|没有，没有！|Méiyǒu, méiyǒu!|없어요, 없어요!|I don't, I don't!|flustered
C|没有？太好了！我们小美也没有。|Méiyǒu? Tài hǎo le! Wǒmen Xiǎo Měi yě méiyǒu.|없어? 잘됐다! 우리 샤오메이도 없단다.|You don't? Wonderful! Our Xiao Mei doesn't either.|excited
B|妈！你说什么呢！|Mā! Nǐ shuō shénme ne!|엄마! 무슨 소리야!|Mom! What are you saying!|flustered
A|阿姨，我明天也没有时间做饭，可以再来吗？|Āyí, wǒ míngtiān yě méiyǒu shíjiān zuò fàn, kěyǐ zài lái ma?|아주머니, 저 내일도 밥할 시간이 없는데 또 와도 돼요?|Auntie, I have no time to cook tomorrow either. May I come again?|teasing'''),
 dict(id='tv_09', by='claude fable 2026-12-21 (외부 검수 반영, 사용자 확정 전)', title='了 필수 다이얼로그 · 다 왔어!', scene='주말, 친구 小杰와 산에 온 학습자. 걸은 지 십 분 만에 투덜대기 시작한다.', register='casual',
  goal='了 하나로 끝난 일(吃了·喝了)과 바뀐 상태(累了·饿了·下雨了·到了), 不…了·别…了',
  speakers={'A': '{name}', 'B': '小杰'},
  keys=[('累了', 'lèi le', '지쳤다', '상태가 바뀌었을 때: 饿了, 渴了, 下雨了'), ('吃了', 'chī le', '먹었다', '끝난 일: 喝了, 走了十分钟'), ('到了', 'dào le', '도착했다', '목적지에 닿았을 때'), ('不走了', 'bù zǒu le', '더는 안 걷는다', '不…了 = 이제 그만')],
  lines='''A|小杰，我累了。|Xiǎo Jié, wǒ lèi le.|샤오제, 나 지쳤어.|Xiao Jie, I'm tired.|sad
B|才走了十分钟，你就累了？|Cái zǒu le shí fēnzhōng, nǐ jiù lèi le?|겨우 십 분 걸었는데 벌써 지쳤어?|We've only walked ten minutes and you're already tired?|surprised
A|我饿了。面包呢？|Wǒ è le. Miànbāo ne?|배고파졌어. 빵은?|I'm hungry. Where's the bread?|neutral
B|面包你已经吃了。|Miànbāo nǐ yǐjīng chī le.|빵은 네가 이미 먹었어.|You already ate the bread.|neutral
A|那我渴了。水呢？|Nà wǒ kě le. Shuǐ ne?|그럼 목말라. 물은?|Then I'm thirsty. Where's the water?|neutral
B|水你也喝了。两瓶都喝了。|Shuǐ nǐ yě hē le. Liǎng píng dōu hē le.|물도 네가 마셨어. 두 병 다 마셨어.|You drank the water, too. Both bottles.|annoyed
A|啊，下雨了！我们回去吧。|À, xià yǔ le! Wǒmen huíqu ba.|어, 비 온다! 우리 돌아가자.|Oh, it's raining! Let's go back.|excited
B|没下雨。是你出汗了。|Méi xià yǔ. Shì nǐ chū hàn le.|비 안 와. 네가 땀 난 거야.|It's not raining. You're just sweating.|tsukkomi
A|我不想走了。真的不走了！|Wǒ bù xiǎng zǒu le. Zhēn de bù zǒu le!|나 이제 걷기 싫어. 진짜 더는 안 걸어!|I don't want to walk anymore. I'm really done walking!|annoyed
B|好了好了，别说了。我们到了。|Hǎo le hǎo le, bié shuō le. Wǒmen dào le.|됐어 됐어, 그만 말해. 우리 다 왔어.|Okay, okay, stop it. We're here.|gentle
A|到了？到山顶了？太好了！|Dào le? Dào shāndǐng le? Tài hǎo le!|다 왔어? 정상에 온 거야? 너무 좋다!|We're here? At the top? Great!|excited
B|不，到山下了。现在开始爬山。|Bù, dào shān xià le. Xiànzài kāishǐ pá shān.|아니, 산 아래에 도착한 거야. 이제부터 등산 시작이야.|No, we're at the foot of the mountain. Now we start climbing.|teasing
A|……那我回家了。再见！|…Nà wǒ huí jiā le. Zàijiàn!|…그럼 난 집에 갈게. 안녕!|…Then I'm going home. Bye!|flustered'''),
 dict(id='tv_10', by='claude fable 2026-12-21 (외부 검수 반영, 사용자 확정 전)', level='L2', title='호칭 필수 다이얼로그 · 아주머니 아니에요', scene='재래시장. 학습자가 친구 小美와 장을 보며 상인들을 부른다. 채소를 파는 젊은 여자, 달걀을 파는 예순 살 아저씨, 배추를 파는 예순쯤의 아주머니.', register='casual',
  goal='모르는 사람을 부르는 말: 美女·帅哥, 叔叔·阿姨, 그리고 姐',
  speakers={'A': '{name}', 'B': '小美', 'C': '小琴', 'D': '国华', 'E': '玉珍'},
  keys=[('美女', 'měinǚ', '(젊은 여자를 부르는 말) 저기요', '시장·가게에서 가볍게 쓰는 말(뜻은 미녀). 회사나 격식 있는 자리, 대만·싱가포르에서는 小姐·女士'), ('帅哥', 'shuàigē', '(젊은 남자를 부르는 말) 저기요', '시장·가게에서 가볍게 쓰는 말(뜻은 미남). 격식 있는 자리에서는 先生'), ('叔叔 / 阿姨', 'shūshu / āyí', '아저씨 / 아주머니', '부모님 또래의 어른을 부를 때'), ('姐', 'jiě', '언니·누나', '나이가 조금 많은 여자를 친근하게 부를 때')],
  lines='''A|阿姨，西红柿多少钱？|Āyí, xīhóngshì duōshao qián?|아주머니, 토마토 얼마예요?|Auntie, how much are the tomatoes?|neutral
C|阿姨？我才二十五岁！|Āyí? Wǒ cái èrshíwǔ suì!|아주머니요? 저 겨우 스물다섯 살이에요!|Auntie? I'm only twenty-five!|annoyed
B|年轻的女生要叫“美女”，男生叫“帅哥”。|Niánqīng de nǚshēng yào jiào "měinǚ", nánshēng jiào "shuàigē".|젊은 여자는 '美女(미녀)', 남자는 '帅哥(미남)'라고 불러야 해.|Call a young woman "měinǚ" (beauty) and a young man "shuàigē" (handsome).|amused
A|对不起，美女！西红柿多少钱？|Duìbuqǐ, měinǚ! Xīhóngshì duōshao qián?|죄송해요, 美女! 토마토 얼마예요?|Sorry, měinǚ! How much are the tomatoes?|flustered
C|这还差不多。四块一斤。|Zhè hái chàbuduō. Sì kuài yì jīn.|이제야 좀 낫네요. 한 근에 4콰이예요.|That's more like it. Four kuai a jin.|cheerful
A|帅哥，鸡蛋怎么卖？|Shuàigē, jīdàn zěnme mài?|帅哥, 달걀 어떻게 팔아요?|Shuàigē, how much are the eggs?|cheerful
D|帅哥？我都六十了！叫我叔叔吧。|Shuàigē? Wǒ dōu liùshí le! Jiào wǒ shūshu ba.|帅哥? 나 벌써 예순이야! 아저씨라고 불러.|Shuàigē? I'm already sixty! Call me Uncle.|amused
B|年纪大的叫“叔叔”“阿姨”。|Niánjì dà de jiào "shūshu" "āyí".|나이 드신 분은 '叔叔(아저씨)', '阿姨(아주머니)'라고 불러.|For older people, say "shūshu" (uncle) and "āyí" (auntie).|neutral
A|明白了。阿姨，白菜多少钱？|Míngbai le. Āyí, báicài duōshao qián?|알겠어. 아주머니, 배추 얼마예요?|Got it. Auntie, how much is the cabbage?|cheerful
E|叫谁阿姨呢？叫姐！|Jiào shéi āyí ne? Jiào jiě!|누구더러 아주머니래? 언니라고 불러!|Who are you calling Auntie? Call me Sis!|annoyed
A|……美女，白菜多少钱？|…Měinǚ, báicài duōshao qián?|…美女, 배추 얼마예요?|…Měinǚ, how much is the cabbage?|flustered
E|哎，真会说话！白菜送你，葱也送你！|Āi, zhēn huì shuōhuà! Báicài sòng nǐ, cōng yě sòng nǐ!|아이고, 말 참 예쁘게 하네! 배추는 그냥 줄게, 파도 줄게!|Oh, what a sweet talker! The cabbage is free, and the scallions, too!|excited
A|小美，我明白了。女的都叫“美女”！|Xiǎo Měi, wǒ míngbai le. Nǚ de dōu jiào "měinǚ"!|샤오메이, 나 알았어. 여자는 다 '美女'라고 부르면 돼!|Xiao Mei, I get it. Just call every woman "měinǚ"!|cheerful
B|哈哈，对。那你怎么叫我？|Hāhā, duì. Nà nǐ zěnme jiào wǒ?|하하, 맞아. 그럼 나는 뭐라고 부를 거야?|Haha, right. Then what do you call me?|teasing
A|你？小美阿姨！|Nǐ? Xiǎo Měi āyí!|너? 샤오메이 아주머니!|You? Auntie Xiao Mei!|teasing
B|你说什么？！今天的菜你一个人拿！|Nǐ shuō shénme?! Jīntiān de cài nǐ yí ge rén ná!|뭐라고?! 오늘 장 본 건 너 혼자 들어!|What did you say?! You're carrying all the groceries yourself today!|shout'''),
]
OUT.mkdir(parents=True, exist_ok=True)
for e in EP:
    turns = []
    for n, ln in enumerate(e.pop('lines').split('\n'), 1):
        sp, zh, py, ko, en, emo = ln.split('|')
        turns.append({'num': n, 'speaker': sp, 'zh': zh, 'pinyin': py, 'ko': ko, 'en': en, 'emotion': emo})
    e['keys'] = [{'zh': a, 'pinyin': b, 'ko': c, 'when': d} for a, b, c, d in e['keys']]
    level, by = e.pop('level', 'L1'), e.pop('by', 'claude 2026-12-14 (사용자 확정, 외부 검수 반영)')   # 편별로 줄 수 있다(없으면 기본값)
    out = {**e, 'level': level, 'series': SERIES, 'by': by, 'turns': turns}
    (OUT / f"{e['id']}.json").write_text(json.dumps(out, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(e['id'], len(turns))
