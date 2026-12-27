import { useId, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import { profileLinkAction, profileNetworkOf, profileNetworks } from './profileLink';

const requestError = (error, fallback) => error.response?.data?.error || fallback;

function ProfileLinkField({ personId, instagramUrls, facebookUrls, odnoklassnikiUrls, onSaved }) {
  const inputId = useId();
  const [value, setValue] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const [photoLink, setPhotoLink] = useState(null);
  const [message, setMessage] = useState('');
  const [error, setError] = useState('');
  const savedLinks = { instagram: instagramUrls, facebook: facebookUrls, odnoklassniki: odnoklassnikiUrls };

  const saveLink = async (link, { pasted = false } = {}) => {
    const { network, action } = profileLinkAction({ link, savedLinks, pasted });
    if (isSaving || action === 'none') {
      return;
    }
    setError('');
    setMessage('');
    setPhotoLink(null);
    if (action === 'invalid') {
      setError('Paste an Instagram, Facebook or Odnoklassniki profile link, like https://www.facebook.com/username.');
      return;
    }
    if (action === 'askForPhoto') {
      setPhotoLink({ network, link: link.trim() });
      return;
    }

    try {
      setIsSaving(true);
      const { linksField } = profileNetworks[network];
      await axios.patch(`/api/people/${personId}`, { person: { [linksField]: [...savedLinks[network], link.trim()] } });
      await onSaved();
      setValue('');
      setPhotoLink({ network, link: link.trim() });
    } catch (saveError) {
      setError(requestError(saveError, 'Failed to save the link.'));
    } finally {
      setIsSaving(false);
    }
  };

  const savePhoto = async () => {
    const { name, avatarPath } = profileNetworks[photoLink.network];
    setError('');
    try {
      setIsSaving(true);
      await axios.post(`/api/people/${personId}/${avatarPath}`, { url: photoLink.link });
      setPhotoLink(null);
      setMessage(`Avatar updated from ${name}.`);
      await onSaved();
    } catch (avatarError) {
      setError(requestError(avatarError, `Failed to load the ${name} photo.`));
    } finally {
      setIsSaving(false);
    }
  };

  const handlePaste = (event) => {
    const pasted = event.clipboardData.getData('text');
    if (!profileNetworkOf(pasted.trim())) {
      return;
    }
    event.preventDefault();
    setValue(pasted.trim());
    saveLink(pasted, { pasted: true });
  };

  const handleKeyDown = (event) => {
    if (event.key === 'Enter') {
      event.preventDefault();
      saveLink(value);
    }
  };

  return (
    <div className="instagram-avatar-field">
      <label htmlFor={inputId}>Add Instagram, Facebook or Odnoklassniki link</label>
      <input
        id={inputId}
        type="url"
        value={value}
        placeholder="https://www.facebook.com/username"
        disabled={isSaving}
        onChange={(event) => setValue(event.target.value)}
        onPaste={handlePaste}
        onKeyDown={handleKeyDown}
        onBlur={() => saveLink(value)}
      />
      {photoLink && (
        <div className="instagram-avatar-prompt" role="alert">
          <p>Use the {profileNetworks[photoLink.network].name} profile photo as this person&apos;s avatar?</p>
          <div className="instagram-avatar-prompt-actions">
            <button type="button" onClick={() => setPhotoLink(null)} disabled={isSaving}>
              Not now
            </button>
            <button type="button" className="instagram-avatar-prompt-ok" onClick={savePhoto} disabled={isSaving}>
              {isSaving ? 'Loading photo...' : 'Use photo'}
            </button>
          </div>
        </div>
      )}
      {message && <p className="instagram-avatar-message">{message}</p>}
      {error && <p className="instagram-avatar-error">{error}</p>}
    </div>
  );
}

ProfileLinkField.propTypes = {
  personId: PropTypes.string.isRequired,
  instagramUrls: PropTypes.arrayOf(PropTypes.string).isRequired,
  facebookUrls: PropTypes.arrayOf(PropTypes.string).isRequired,
  odnoklassnikiUrls: PropTypes.arrayOf(PropTypes.string).isRequired,
  onSaved: PropTypes.func.isRequired,
};

export default ProfileLinkField;
