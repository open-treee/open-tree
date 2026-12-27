const facebookHosts = ['facebook.com', 'www.facebook.com', 'm.facebook.com', 'web.facebook.com'];
const usernameMinLength = 5;
const usernameMaxLength = 50;
const usernamePattern = new RegExp(`^[a-z0-9.]{${usernameMinLength},${usernameMaxLength}}$`);
const numericIdPattern = /^\d+$/;
const opaqueIdPattern = /^[a-z0-9_-]+$/i;
const notProfiles = new Set([
  'bookmarks', 'events', 'friends', 'gaming', 'groups', 'hashtag', 'marketplace', 'memories', 'messages',
  'notifications', 'pages', 'people', 'photo', 'photos', 'reels', 'saved', 'search', 'settings', 'stories',
  'videos', 'watch',
]);

const parseLink = (link) => {
  try {
    return new URL(link.trim());
  } catch {
    return null;
  }
};

export const facebookProfileId = (link) => {
  const url = parseLink(link);
  if (url?.protocol !== 'https:' || !facebookHosts.includes(url.hostname)) {
    return '';
  }

  const [firstSegment = '', secondSegment = '', thirdSegment = ''] = url.pathname.split('/').filter(Boolean);
  if (firstSegment === 'profile.php') {
    const id = url.searchParams.get('id') || '';
    return numericIdPattern.test(id) ? id : '';
  }
  if (firstSegment === 'people') {
    return secondSegment && opaqueIdPattern.test(thirdSegment) ? thirdSegment : '';
  }

  const username = firstSegment.toLowerCase();
  const isProfile = usernamePattern.test(username) && !username.endsWith('.php') && !notProfiles.has(username);
  return isProfile ? username : '';
};
