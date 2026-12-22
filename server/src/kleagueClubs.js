// K리그 구단. short 는 공식 기록에 나오는 이름들(예전 이름 포함), code 는 공식 사이트의 구단 번호
const BASE = 990000; // football-data 의 구단 번호와 겹치지 않게
export const teamIdOf = (code) => BASE + Number(code.slice(1));
export const codeOf = (teamId) => `K${String(teamId - BASE).padStart(2, '0')}`;
export const isKLeagueTeam = (id) => Number(id) > BASE && Number(id) < BASE + 100;
export const isKLeaguePlayer = (id) => Number(id) > 19_000_000; // 공식 선수 번호는 입단 연도로 시작한다 (20250044)
export const crestOf = (code) => `https://www.kleague.com/assets/images/emblem/emblem_${code}@3x.png`;

const club = (short, en, ko, tla, founded) => ({ short: short.split('/'), en, ko, tla, founded });
export const CLUBS = {
  K01: club('울산', 'Ulsan HD', '울산 HD', 'ULS', 1983),
  K02: club('수원', 'Suwon Samsung Bluewings', '수원 삼성', 'SSB', 1995),
  K03: club('포항', 'Pohang Steelers', '포항 스틸러스', 'POH', 1973),
  K04: club('제주', 'Jeju SK', '제주 SK', 'JEJ', 1982),
  K05: club('전북', 'Jeonbuk Hyundai Motors', '전북 현대', 'JEO', 1994),
  K06: club('부산', 'Busan IPark', '부산 아이파크', 'BUS', 1979),
  K07: club('전남', 'Jeonnam Dragons', '전남 드래곤즈', 'JND', 1994),
  K08: club('성남/성남일화', 'Seongnam FC', '성남 FC', 'SEO', 1989),
  K09: club('서울', 'FC Seoul', 'FC 서울', 'SEL', 1983),
  K10: club('대전', 'Daejeon Hana Citizen', '대전 하나 시티즌', 'DAE', 1997),
  K17: club('대구', 'Daegu FC', '대구 FC', 'DGU', 2002),
  K18: club('인천', 'Incheon United', '인천 유나이티드', 'INC', 2003),
  K20: club('경남', 'Gyeongnam FC', '경남 FC', 'GYE', 2006),
  K21: club('강원', 'Gangwon FC', '강원 FC', 'GAN', 2008),
  K22: club('광주', 'Gwangju FC', '광주 FC', 'GWA', 2010),
  K23: club('상주', 'Sangju Sangmu', '상주 상무', 'SAN', 2011),
  K25: club('고양', 'Goyang Zaicro', '고양 자이크로', 'GOY', 1999),
  K26: club('부천', 'Bucheon FC 1995', '부천 FC 1995', 'BUC', 2007),
  K27: club('안양', 'FC Anyang', 'FC 안양', 'ANY', 2013),
  K28: club('충주', 'Chungju Hummel', '충주 험멜', 'CHU', 1999),
  K29: club('수원FC', 'Suwon FC', '수원 FC', 'SFC', 2003),
  K31: club('서울E/서울 이랜드', 'Seoul E-Land', '서울 이랜드', 'SEE', 2014),
  K32: club('안산', 'Ansan Greeners', '안산 그리너스', 'ANS', 2017),
  K33: club('아산', 'Asan Mugunghwa', '아산 무궁화', 'ASM', 2017),
  K34: club('충남아산', 'Chungnam Asan', '충남아산 FC', 'CHA', 2020),
  K35: club('김천', 'Gimcheon Sangmu', '김천 상무', 'GIM', 2021),
  K36: club('김포', 'Gimpo FC', '김포 FC', 'GMP', 2013),
  K37: club('충북청주', 'Chungbuk Cheongju', '충북청주 FC', 'CHE', 2002),
  K38: club('천안', 'Cheonan City', '천안시티 FC', 'CHN', 2008),
  K39: club('화성', 'Hwaseong FC', '화성 FC', 'HWA', 2013),
  K40: club('파주', 'Paju Frontier', '파주 프런티어', 'PAJ', 2012),
  K41: club('김해', 'Gimhae FC', '김해 FC', 'GMH', 2008),
  K42: club('용인', 'Yongin FC', '용인 FC', 'YON', 2025),
};
export const clubByShort = (short) => {
  const hit = Object.entries(CLUBS).find(([, c]) => c.short.includes(short));
  return hit ? { code: hit[0], ...hit[1] } : null;
};
