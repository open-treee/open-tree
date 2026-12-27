import { instagramUsername, isInstagramProfileUrl } from './instagramLink.js';
import { facebookProfileId } from './facebookLink.js';
import { odnoklassnikiProfileId } from './odnoklassnikiLink.js';

export const profileNetworks = {
  instagram: {
    name: 'Instagram',
    linksField: 'instagram_urls',
    avatarPath: 'instagram_avatar',
    profilePath: 'instagram_profile',
    profileKey: (link) => (isInstagramProfileUrl(link) ? instagramUsername(link) : ''),
  },
  facebook: {
    name: 'Facebook',
    linksField: 'facebook_urls',
    avatarPath: 'facebook_avatar',
    profilePath: 'facebook_profile',
    profileKey: facebookProfileId,
  },
  odnoklassniki: {
    name: 'Odnoklassniki',
    linksField: 'odnoklassniki_urls',
    avatarPath: 'odnoklassniki_avatar',
    profilePath: 'odnoklassniki_profile',
    profileKey: odnoklassnikiProfileId,
  },
};

export const profileNetworkOf = (link) => Object.keys(profileNetworks)
  .find((network) => profileNetworks[network].profileKey(link));

export const importNetworkOf = (link) => profileNetworks[profileNetworkOf(link)];

export const profileLinkAction = ({ link, savedLinks, pasted = false }) => {
  const trimmed = link.trim();
  if (!trimmed) {
    return { action: 'none' };
  }
  const network = profileNetworkOf(trimmed);
  if (!network) {
    return { action: 'invalid' };
  }

  const { profileKey } = profileNetworks[network];
  const isSaved = savedLinks[network].some((savedLink) => profileKey(savedLink) === profileKey(trimmed));
  if (isSaved) {
    return { network, action: pasted ? 'askForPhoto' : 'none' };
  }
  return { network, action: 'add' };
};
