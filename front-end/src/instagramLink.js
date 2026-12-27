const instagramHosts = ['instagram.com', 'www.instagram.com'];
const profilePathSegmentCount = 1;

export const isInstagramProfileUrl = (text) => {
  try {
    const url = new URL(text.trim());
    const pathSegments = url.pathname.split('/').filter(Boolean);
    return url.protocol === 'https:'
      && instagramHosts.includes(url.hostname)
      && pathSegments.length === profilePathSegmentCount;
  } catch {
    return false;
  }
};

export const instagramUsername = (link) => {
  try {
    const [username = ''] = new URL(link.trim()).pathname.split('/').filter(Boolean);
    return username.toLowerCase();
  } catch {
    return '';
  }
};
