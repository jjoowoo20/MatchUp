// K리그 선수 영문 이름. 공식 표기("Inwoo BACK", "HYEONUNG JEONG")가 제각각이라 "Baek In-woo" 모양으로 맞춘다.
const FIRST = ['g', 'kk', 'n', 'd', 'tt', 'r', 'm', 'b', 'pp', 's', 'ss', '', 'j', 'jj', 'ch', 'k', 't', 'p', 'h'];
const MIDDLE = ['a', 'ae', 'ya', 'yae', 'eo', 'e', 'yeo', 'ye', 'o', 'wa', 'wae', 'oe', 'yo', 'u', 'wo', 'we', 'wi', 'yu', 'eu', 'ui', 'i'];
const LAST = ['', 'k', 'k', 'k', 'n', 'n', 'n', 't', 'l', 'k', 'm', 'l', 'l', 'l', 'p', 'l', 'm', 'p', 'p', 't', 't', 'ng', 't', 't', 'k', 't', 'p', 't'];
const SURNAMES = {
  김: 'Kim', 이: 'Lee', 박: 'Park', 최: 'Choi', 정: 'Jeong', 강: 'Kang', 조: 'Cho', 윤: 'Yoon', 장: 'Jang', 임: 'Lim', 오: 'Oh', 한: 'Han', 신: 'Shin', 서: 'Seo',
  권: 'Kwon', 황: 'Hwang', 안: 'Ahn', 송: 'Song', 류: 'Ryu', 유: 'Yoo', 홍: 'Hong', 전: 'Jeon', 고: 'Ko', 문: 'Moon', 양: 'Yang', 손: 'Son', 배: 'Bae', 백: 'Baek',
  허: 'Heo', 남: 'Nam', 심: 'Shim', 노: 'Noh', 하: 'Ha', 곽: 'Kwak', 성: 'Sung', 차: 'Cha', 주: 'Joo', 우: 'Woo', 구: 'Koo', 나: 'Na', 민: 'Min', 진: 'Jin', 지: 'Ji',
  엄: 'Eom', 채: 'Chae', 원: 'Won', 천: 'Cheon', 방: 'Bang', 공: 'Kong', 현: 'Hyun', 함: 'Ham', 변: 'Byun', 염: 'Yeom', 여: 'Yeo', 추: 'Chu', 도: 'Do', 소: 'So', 석: 'Seok', 설: 'Seol',
  선: 'Sun', 길: 'Gil', 연: 'Yeon', 위: 'Wi', 표: 'Pyo', 명: 'Myung', 기: 'Ki', 반: 'Ban', 라: 'Ra', 왕: 'Wang', 금: 'Keum', 옥: 'Ok', 육: 'Yook', 인: 'In', 맹: 'Maeng', 제: 'Je', 모: 'Mo', 탁: 'Tak', 국: 'Kook', 어: 'Eo', 은: 'Eun', 편: 'Pyeon', 용: 'Yong', 예: 'Ye', 봉: 'Bong', 사: 'Sa', 부: 'Boo', 마: 'Ma', 감: 'Kam', 태: 'Tae', 피: 'Pi', 복: 'Bok', 승: 'Seung', 범: 'Beom', 호: 'Ho',
};
const SYLLABLES = { 우: 'woo', 영: 'young', 현: 'hyun', 준: 'jun', 희: 'hee', 리: 'ri', 이: 'i', 선: 'seon' };

function syllable(ch) {
  const code = ch.charCodeAt(0) - 0xac00;
  if (code < 0 || code > 11171) return ch;
  return SYLLABLES[ch] ?? FIRST[Math.floor(code / 588)] + MIDDLE[Math.floor((code % 588) / 28)] + LAST[code % 28];
}
const capital = (s) => s.charAt(0).toUpperCase() + s.slice(1);

/** "백인우" → "Baek In-woo" */
export function englishName(ko) {
  const name = ko.replace(/\s/g, '');
  const two = /^(남궁|선우|독고|황보|제갈|사공)/.test(name) ? 2 : 1;
  const family = two === 1 ? SURNAMES[name[0]] ?? capital(syllable(name[0])) : capital([...name.slice(0, 2)].map(syllable).join(''));
  return `${family} ${capital([...name.slice(two)].map(syllable).join('-'))}`;
}

/** 외국인 선수: 공식 번호 → 널리 쓰는 이름 (필요하면 위키데이터 번호) */
export const foreign = {
  20170095: { name: "Marcos Vinicius", q: 'Q28944121' },
  20200151: { name: "Leandro Ribeiro", q: 'Q18719508' },
  20220353: { name: "Jefferson Galego", q: 'Q101247588' },
  20240126: { name: "Ítalo Barcelos" },
  20240236: { name: "Ri Yong-jik", q: 'Q15402035' },
  20240254: { name: "Leonardo Ruiz", q: 'Q23542547' },
  20240324: { name: "Yazan Al-Arab", q: 'Q47105682' },
  20250194: { name: "Pedrinho Ferreira" },
  20260043: { name: "Abdallah Hleihel", q: 'Q107996755' },
  20260091: { name: "Airton Moisés", q: 'Q109283091' },
  20260221: { name: "Julien Célestine", q: 'Q105082318' },
  20260228: { name: "Emerson Negueba", q: 'Q117117800' },
  20260351: { name: "Emir Saitoski" },
  20260357: { name: "Blaise Tsague" },
  20260365: { name: "Ítalo Vargas", q: 'Q137823628' },
  20260374: { name: "Vinicius Dodô" },
  20260383: { name: "Gustavo Nescau", q: 'Q109324239' },
};
