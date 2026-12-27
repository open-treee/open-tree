const odnoklassnikiHosts = [
  'ok.ru', 'www.ok.ru', 'm.ok.ru', 'odnoklassniki.ru', 'www.odnoklassniki.ru', 'm.odnoklassniki.ru',
];
const webProtocols = ['http:', 'https:'];
const profileSegment = 'profile';
const numericIdPattern = /^\d+$/;
const usernamePattern = /^[a-z0-9][a-z0-9._-]*$/;
const notProfiles = new Set([
  profileSegment, 'about', 'app', 'apps', 'discussions', 'dk', 'events', 'feed', 'friends', 'game', 'games', 'gifts',
  'group', 'groups', 'guests', 'help', 'live', 'mall', 'marks', 'messages', 'music', 'photo', 'photos', 'promo',
  'search', 'settings', 'shop', 'topic', 'video',
]);

export const odnoklassnikiProfileId = (link) => {
  try {
    const url = new URL(link.trim());
    if (!webProtocols.includes(url.protocol) || !odnoklassnikiHosts.includes(url.hostname)) {
      return '';
    }
    const [first = '', second = ''] = url.pathname.toLowerCase().split('/').filter(Boolean);
    if (first === profileSegment) {
      return numericIdPattern.test(second) ? second : '';
    }
    return usernamePattern.test(first) && !notProfiles.has(first) ? first : '';
  } catch {
    return '';
  }
};
