import 'i18n.dart';

// 구단 / 선수 한글 이름 (한국어 모드에서만 사용).
// 목록에 없는 이름은 영어 그대로 보여준다. 선수 사진은 영어 이름으로 찾으니 원래 이름은 바꾸지 않는다.

/// 악센트/대소문자/구단 접미사 무시하고 비교하기 위한 키
String _key(String s) => s
    .toLowerCase()
    .replaceAll(RegExp(r'[áàâäãå]'), 'a')
    .replaceAll(RegExp(r'[éèêë]'), 'e')
    .replaceAll(RegExp(r'[íìîï]'), 'i')
    .replaceAll(RegExp(r'[óòôöõø]'), 'o')
    .replaceAll(RegExp(r'[úùûü]'), 'u')
    .replaceAll('ß', 'ss')
    .replaceAll('ç', 'c')
    .replaceAll('ñ', 'n')
    .replaceAll(RegExp(r'\b(fc|afc)\b'), '')
    .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

const _teams = <String, String>{
  'arsenal': '아스널',
  'aston villa': '애스턴 빌라',
  'bournemouth': '본머스',
  'brentford': '브렌트퍼드',
  'brighton hove albion': '브라이턴',
  'brighton and hove albion': '브라이턴',
  'brighton hove': '브라이턴',
  'brighton': '브라이턴',
  'burnley': '번리',
  'chelsea': '첼시',
  'coventry city': '코번트리',
  'coventry': '코번트리',
  'crystal palace': '크리스털 팰리스',
  'everton': '에버턴',
  'fulham': '풀럼',
  'hull city': '헐 시티',
  'hull': '헐 시티',
  'ipswich town': '입스위치',
  'ipswich': '입스위치',
  'leeds united': '리즈',
  'leeds': '리즈',
  'leicester city': '레스터',
  'leicester': '레스터',
  'liverpool': '리버풀',
  'manchester city': '맨시티',
  'man city': '맨시티',
  'manchester united': '맨유',
  'man united': '맨유',
  'newcastle united': '뉴캐슬',
  'newcastle': '뉴캐슬',
  'nottingham forest': '노팅엄 포리스트',
  'nottingham': '노팅엄 포리스트',
  'nott m forest': '노팅엄 포리스트',
  'sheffield united': '셰필드 유나이티드',
  'southampton': '사우샘프턴',
  'sunderland': '선덜랜드',
  'tottenham hotspur': '토트넘',
  'tottenham': '토트넘',
  'west ham united': '웨스트햄',
  'west ham': '웨스트햄',
  'wolverhampton wanderers': '울버햄튼',
  'wolves': '울버햄튼',
};

const _players = <String, String>{
  // 득점 상위
  'erling haaland': '엘링 홀란',
  'dominic calvert lewin': '도미닉 칼버트루인',
  'nicolas jackson': '니콜라 잭슨',
  'harvey barnes': '하비 반스',
  'thierno barry': '티에르노 바리',
  'alexander isak': '알렉산데르 이사크',
  'bruno fernandes': '브루노 페르난데스',
  'oliver mcburnie': '올리버 맥버니',
  'kai havertz': '카이 하베르츠',
  'marcus tavernier': '마커스 태버니어',
  'morgan rogers': '모건 로저스',
  'pascal gross': '파스칼 그로스',
  'alysson': '알리송',
  'evanilson': '에바니우송',
  'martin odegaard': '마르틴 외데고르',
  'keane lewis potter': '킨 루이스포터',
  'joao pedro': '주앙 페드루',
  'rayan cherki': '라얀 셰르키',
  'bryan mbeumo': '브라이언 음뵈모',
  'liam delap': '리엄 델랍',
  'jean philippe mateta': '장필리프 마테타',
  'kiernan dewsbury hall': '키어넌 듀스버리홀',
  'cole palmer': '콜 파머',
  'dan ndoye': '단 은도예',
  'kevin schade': '케빈 샤데',
  'noah okafor': '노아 오카포',
  'jack rudoni': '잭 루도니',
  'diego gomez': '디에고 고메스',
  // 아스널
  'david raya': '다비드 라야',
  'kepa arrizabalaga': '케파 아리사발라가',
  'william saliba': '윌리엄 살리바',
  'gabriel magalhaes': '가브리엘 마갈량이스',
  'ben white': '벤 화이트',
  'jurrien timber': '위리엔 팀버르',
  'ezri konsa': '에즈리 콘사',
  'cristhian mosquera': '크리스티안 모스케라',
  'declan rice': '데클런 라이스',
  'bruno guimaraes': '브루노 기마랑이스',
  'eberechi eze': '에베레치 에제',
  'bukayo saka': '부카요 사카',
  'christos tzolis': '흐리스토스 촐리스',
  'gabriel martinelli': '가브리에우 마르티넬리',
  'leandro trossard': '레안드로 트로사르',
  'viktor gyokeres': '빅토르 요케레스',
  'mikel merino': '미켈 메리노',
  'martin zubimendi': '마르틴 수비멘디',
  'noni madueke': '노니 마두에케',
  'riccardo calafiori': '리카르도 칼라피오리',
  'myles lewis skelly': '마일스 루이스스켈리',
  'ethan nwaneri': '에단 은와네리',
  // 맨시티
  'ederson': '에데르송',
  'gianluigi donnarumma': '잔루이지 돈나룸마',
  'ruben dias': '후벵 디아스',
  'josko gvardiol': '요슈코 그바르디올',
  'john stones': '존 스톤스',
  'nathan ake': '네이선 아케',
  'rodri': '로드리',
  'phil foden': '필 포든',
  'bernardo silva': '베르나르두 실바',
  'jeremy doku': '제레미 도쿠',
  'omar marmoush': '오마르 마르무시',
  'tijjani reijnders': '티자니 레인더르스',
  'savinho': '사비뉴',
  // 리버풀
  'alisson': '알리송',
  'alisson becker': '알리송',
  'virgil van dijk': '버질 판다이크',
  'ibrahima konate': '이브라히마 코나테',
  'andrew robertson': '앤드루 로버트슨',
  'alexis mac allister': '알렉시스 맥알리스터',
  'dominik szoboszlai': '도미니크 소보슬라이',
  'ryan gravenberch': '라이언 흐라벤베르흐',
  'florian wirtz': '플로리안 비르츠',
  'mohamed salah': '모하메드 살라',
  'cody gakpo': '코디 각포',
  'hugo ekitike': '위고 에키티케',
  'federico chiesa': '페데리코 키에사',
  'curtis jones': '커티스 존스',
  // 첼시
  'robert sanchez': '로베르트 산체스',
  'levi colwill': '리바이 콜윌',
  'reece james': '리스 제임스',
  'marc cucurella': '마르크 쿠쿠레야',
  'moises caicedo': '모이세스 카이세도',
  'enzo fernandez': '엔소 페르난데스',
  'pedro neto': '페드루 네투',
  'estevao': '이스테방',
  'jamie gittens': '제이미 기튼스',
  'wesley fofana': '웨슬리 포파나',
  'malo gusto': '말로 귀스토',
  // 토트넘
  'guglielmo vicario': '굴리엘모 비카리오',
  'cristian romero': '크리스티안 로메로',
  'micky van de ven': '미키 판더펜',
  'pedro porro': '페드로 포로',
  'destiny udogie': '데스티니 우도지',
  'james maddison': '제임스 매디슨',
  'pape matar sarr': '파페 마타르 사르',
  'rodrigo bentancur': '로드리고 벤탄쿠르',
  'dejan kulusevski': '데얀 쿨루세브스키',
  'dominic solanke': '도미닉 솔란케',
  'richarlison': '히샤를리송',
  'mohammed kudus': '모하메드 쿠두스',
  'brennan johnson': '브레넌 존슨',
  'xavi simons': '사비 시몬스',
  'son heung min': '손흥민',
  // 맨유
  'andre onana': '안드레 오나나',
  'senne lammens': '센 라먼스',
  'lisandro martinez': '리산드로 마르티네스',
  'harry maguire': '해리 매과이어',
  'matthijs de ligt': '마테이스 더리흐트',
  'leny yoro': '레니 요로',
  'diogo dalot': '디오구 달로',
  'kobbie mainoo': '코비 마이누',
  'manuel ugarte': '마누엘 우가르테',
  'casemiro': '카세미루',
  'amad diallo': '아마드 디알로',
  'matheus cunha': '마테우스 쿠냐',
  'benjamin sesko': '베냐민 세슈코',
  'rasmus hojlund': '라스무스 회이룬',
  'mason mount': '메이슨 마운트',
  // 뉴캐슬
  'nick pope': '닉 포프',
  'sven botman': '스벤 보트만',
  'kieran trippier': '키어런 트리피어',
  'sandro tonali': '산드로 토날리',
  'joelinton': '조엘링통',
  'anthony gordon': '앤서니 고든',
  'nick woltemade': '닉 볼테마데',
  'yoane wissa': '요안 위사',
  'jacob murphy': '제이콥 머피',
  // 애스턴 빌라
  'emiliano martinez': '에밀리아노 마르티네스',
  'ezri konsa ngoyo': '에즈리 콘사',
  'youri tielemans': '유리 틸레망스',
  'john mcginn': '존 맥긴',
  'boubacar kamara': '부바카르 카마라',
  'ollie watkins': '올리 왓킨스',
  'leon bailey': '레온 베일리',
  // 브라이턴
  'kaoru mitoma': '미토마 가오루',
  'danny welbeck': '대니 웰벡',
  'yankuba minteh': '얀쿠바 민테',
  'carlos baleba': '카를로스 발레바',
  'jan paul van hecke': '얀 파울 판헤커',
  'georginio rutter': '조르지니오 뤼테르',
  // 기타
  'jarrod bowen': '재러드 보언',
  'lucas paqueta': '루카스 파케타',
  'chris wood': '크리스 우드',
  'morgan gibbs white': '모건 깁스화이트',
  'murillo': '무릴루',
  'iliman ndiaye': '일리망 은디아예',
  'jordan pickford': '조던 픽퍼드',
  'jack grealish': '잭 그릴리시',
  'raul jimenez': '라울 히메네스',
  'alex iwobi': '알렉스 이워비',
  'adama traore': '아다마 트라오레',
  'antoine semenyo': '앙투안 세메뇨',
  'justin kluivert': '저스틴 클라위버르트',
  'adam wharton': '애덤 워턴',
  'marc guehi': '마크 게히',
  'dean henderson': '딘 헨더슨',
  'ismaila sarr': '이스마일라 사르',
  'igor thiago': '이고르 치아구',
  'mikkel damsgaard': '미켈 담스고르',
  'hwang hee chan': '황희찬',
  'joao palhinha': '주앙 팔리냐',
};

/// 한국어 구단 이름 (없으면 null)
String? koTeam(String name) => _teams[_key(name)];

/// 한국어 선수 이름 (없으면 null)
String? koPlayer(String name) => _players[_key(name)];

/// 화면에 보일 구단 이름 (한국어 모드면 한글, 없으면 원래 이름)
String displayTeamName(String name) =>
    I18n.isEn ? name : (koTeam(name) ?? name);

/// 화면에 보일 선수 이름 (한국어 모드면 한글, 없으면 원래 이름)
String displayPlayerName(String name) =>
    I18n.isEn ? name : (koPlayer(name) ?? name);
