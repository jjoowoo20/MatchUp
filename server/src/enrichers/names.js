// 이름 비교 (악센트·대소문자 무시). 다른 사람 정보가 붙지 않도록 생년월일이 같을 때만 쓴다.
const LETTERS = { ø: 'o', đ: 'd', ð: 'd', ł: 'l', ı: 'i', ß: 'ss', æ: 'ae', œ: 'oe', ə: 'e', þ: 'th' };

export const words = (n) => (n ?? '').toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '')
  .replace(/[øđðłıßæœəþ]/g, (c) => LETTERS[c]).split(/[^a-z]+/).filter((w) => w.length > 1);

/** 0 = 다른 사람. 성이 같거나, 등록된 이름이 통째로 들어 있을 때만 점수를 준다 */
export function sameName(name, other) {
  const mine = words(name);
  const theirs = words(other);
  if (!mine.length || !theirs.length) return 0;
  const wanted = new Set(mine);
  if (!theirs.includes(mine.at(-1)) && !theirs.every((w) => wanted.has(w))) return 0;
  const shared = theirs.filter((w) => wanted.has(w)).length;
  return shared + (shared === wanted.size && shared === theirs.length ? 1 : 0);
}
