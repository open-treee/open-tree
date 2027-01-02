import { useEffect, useId, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import BaptismFields from './BaptismFields';
import { emptyBaptismForm } from './baptism';
import PersonDateField from './PersonDateField';
import { PersonAvatars } from './PersonAvatar';
import { buildNewPersonPayload } from './relativeActions';
import { importNetworkOf } from './profileLink';
import InstagramCandidateReview from './InstagramCandidateReview';
import { useDismissOnOutsideClick } from './useDismissOnOutsideClick';

const emptyNewPersonForm = {
  profileUrl: '',
  firstName: '',
  lastName: '',
  thirdName: '',
  maidenName: '',
  nameTokens: '',
  shareNameTokens: false,
  gender: 'male',
  birthDate: '',
  endDate: '',
  city: '',
  birthPlace: '',
  ...emptyBaptismForm,
};

const requestError = (error, fallback) => error.response?.data?.error || fallback;
const normalizeName = (name) => name.trim().toLocaleLowerCase().replace(/\s+/g, ' ');

function NewPersonModal({ onClose, onCreated, onImported }) {
  const modalRef = useRef(null);
  const nameTokensId = useId();
  const [form, setForm] = useState(emptyNewPersonForm);
  const [useProfilePhoto, setUseProfilePhoto] = useState(true);
  const [loadedProfileUrl, setLoadedProfileUrl] = useState('');
  const [isLoadingProfile, setIsLoadingProfile] = useState(false);
  const [profileError, setProfileError] = useState('');
  const [matchingFamilies, setMatchingFamilies] = useState([]);
  const [isSearchingNames, setIsSearchingNames] = useState(false);
  const [nameSearchError, setNameSearchError] = useState('');
  const [error, setError] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const [isReviewScanning, setIsReviewScanning] = useState(false);
  const [photo, setPhoto] = useState(null);
  const [photoPreview, setPhotoPreview] = useState('');

  const isScanningNetwork = isReviewScanning;
  const linkNetwork = importNetworkOf(form.profileUrl);

  useDismissOnOutsideClick(!isScanningNetwork, modalRef, onClose);

  useEffect(() => {
    if (!photo) {
      setPhotoPreview('');
      return undefined;
    }
    const url = URL.createObjectURL(photo);
    setPhotoPreview(url);
    return () => URL.revokeObjectURL(url);
  }, [photo]);

  const handlePhotoPaste = (event) => {
    const file = [...event.clipboardData.files].find(({ type }) => type.startsWith('image/'));
    if (!file) {
      return;
    }
    event.preventDefault();
    setPhoto(file);
  };

  const handlePhotoSelect = (event) => {
    const file = event.target.files?.[0];
    event.target.value = '';
    if (file) {
      setPhoto(file);
    }
  };

  const change = (field) => (value) => setForm((current) => ({ ...current, [field]: value }));
  const changeInput = (field) => (event) => change(field)(event.target.value);
  const changePersonName = (field) => (event) => {
    setMatchingFamilies([]);
    setNameSearchError('');
    changeInput(field)(event);
  };

  const loadProfile = async (link) => {
    const trimmed = link.trim();
    if (!trimmed || trimmed === loadedProfileUrl || isLoadingProfile) {
      return;
    }
    setProfileError('');
    setMatchingFamilies([]);
    setNameSearchError('');
    const network = importNetworkOf(trimmed);
    if (!network) {
      setProfileError('Paste an Instagram, Facebook or Odnoklassniki profile link, like https://www.facebook.com/username.');
      return;
    }

    try {
      setIsLoadingProfile(true);
      const { data: profile } = await axios.get(`/api/${network.profilePath}`, { params: { url: trimmed } });
      setLoadedProfileUrl(profile.url);
      setForm((current) => ({
        ...current,
        profileUrl: profile.url,
        firstName: profile.first_name || current.firstName,
        lastName: profile.last_name || current.lastName,
        city: profile.city || current.city,
      }));
      setIsLoadingProfile(false);
      if (profile.first_name && profile.last_name) {
        try {
          setIsSearchingNames(true);
          const { data: families } = await axios.get('/api/couples', {
            params: { q: `${profile.first_name} ${profile.last_name}` },
          });
          const profileName = normalizeName(`${profile.first_name} ${profile.last_name}`);
          setMatchingFamilies(families.filter(({ people }) => (
            people.some(({ name }) => normalizeName(name) === profileName)
          )));
        } catch {
          setNameSearchError('Could not check for existing people. You can still save.');
        } finally {
          setIsSearchingNames(false);
        }
      }
    } catch (loadError) {
      setProfileError(requestError(loadError, `Failed to load the ${network.name} profile.`));
    } finally {
      setIsLoadingProfile(false);
    }
  };

  const handleLinkPaste = (event) => {
    const pasted = event.clipboardData.getData('text');
    if (!importNetworkOf(pasted)) {
      return;
    }
    event.preventDefault();
    change('profileUrl')(pasted.trim());
    loadProfile(pasted);
  };

  const handleLinkKeyDown = (event) => {
    if (event.key === 'Enter') {
      event.preventDefault();
      loadProfile(form.profileUrl);
    }
  };

  const attachProfilePhoto = async (personId) => {
    try {
      await axios.post(`/api/people/${personId}/${linkNetwork.avatarPath}`, { url: form.profileUrl.trim() });
    } catch (photoError) {
      window.alert(`The person was added, but the ${linkNetwork.name} photo was not saved: ${requestError(photoError, 'unknown error')}`);
    }
  };

  const uploadPhoto = async (personId) => {
    const formData = new FormData();
    formData.append('person[avatar]', photo);
    try {
      await axios.patch(`/api/people/${personId}`, formData, {
        headers: { 'Content-Type': 'multipart/form-data' },
      });
    } catch (photoError) {
      window.alert(`The person was added, but the photo was not saved: ${requestError(photoError, 'unknown error')}`);
    }
  };

  const handleSubmit = async (event) => {
    event.preventDefault();
    setError('');
    if (form.profileUrl.trim() && !linkNetwork) {
      setError('Fix the profile link or clear it.');
      return;
    }

    try {
      setIsSaving(true);
      const { data: person } = await axios.post('/api/people', buildNewPersonPayload(form));
      if (photo) {
        await uploadPhoto(person.id);
      } else if (linkNetwork && useProfilePhoto) {
        await attachProfilePhoto(person.id);
      }
      const { data: details } = await axios.get(`/api/people/${person.id}`);
      await onCreated(details.couples[0]?.id);
    } catch (requestFailure) {
      setError(requestError(requestFailure, 'Failed to add the person.'));
      setIsSaving(false);
    }
  };

  return (
    <div className="person-action-overlay" role="dialog" aria-modal="true">
      <div className="person-action-modal" ref={modalRef}>
        <div className="person-action-header">
          <div>
            <span className="person-action-kicker">Family tree</span>
            <h3>Add person</h3>
          </div>
          <button type="button" onClick={onClose} aria-label="Close" disabled={isScanningNetwork}>
            ✕
          </button>
        </div>
        <form className="person-action-form" onSubmit={handleSubmit}>
          <div className="person-action-fields">
            <label className="person-action-wide">
              Instagram, Facebook or Odnoklassniki link
              <input
                type="url"
                value={form.profileUrl}
                placeholder="Paste a link to fill in the form"
                disabled={isLoadingProfile || isSearchingNames || isScanningNetwork}
                onChange={(event) => {
                  setMatchingFamilies([]);
                  setNameSearchError('');
                  changeInput('profileUrl')(event);
                }}
                onPaste={handleLinkPaste}
                onKeyDown={handleLinkKeyDown}
                onBlur={() => loadProfile(form.profileUrl)}
                autoFocus
              />
            </label>
            {isLoadingProfile && <p className="person-action-note">Loading the profile...</p>}
            {profileError && <p className="person-action-error person-action-wide">{profileError}</p>}
            <div className="person-action-network person-action-wide">
              <InstagramCandidateReview
                profileUrl={form.profileUrl}
                onImported={onImported}
                onScanningChange={setIsReviewScanning}
              />
            </div>
            {isSearchingNames && <p className="person-action-note">Checking existing people...</p>}
            {nameSearchError && <p className="person-action-note">{nameSearchError}</p>}
            {matchingFamilies.length > 0 && (
              <fieldset className="person-action-relationship person-action-wide">
                <legend>People with this name already exist</legend>
                <p className="person-action-note">You can still save another person:</p>
                <ul className="photo-search-results existing-parent-results">
                  {matchingFamilies.map((family) => (
                    <li key={family.id}>
                      <PersonAvatars people={family.people} />
                      <span>{family.name}</span>
                    </li>
                  ))}
                </ul>
              </fieldset>
            )}
            {linkNetwork && !photo && (
              <label className="person-action-checkbox person-action-wide">
                <input
                  type="checkbox"
                  checked={useProfilePhoto}
                  disabled={isScanningNetwork}
                  onChange={(event) => setUseProfilePhoto(event.target.checked)}
                />
                Save the {linkNetwork.name} photo as the avatar for future duplicate checks
              </label>
            )}
            <div className="avatar-paste person-action-wide" tabIndex={0} onPaste={handlePhotoPaste}>
              <p>Click here and paste an image, or choose a file.</p>
              <input type="file" accept="image/*" aria-label="Photo of the new person" onChange={handlePhotoSelect} />
            </div>
            {photoPreview && (
              <div className="photo-preview person-action-wide">
                <img src={photoPreview} alt="New person's photo" />
                <button type="button" className="person-action-cancel" onClick={() => setPhoto(null)}>
                  Remove photo
                </button>
              </div>
            )}
            <label>
              First name
              <input
                type="text"
                value={form.firstName}
                placeholder="Unknown"
                disabled={isSearchingNames}
                onChange={changePersonName('firstName')}
              />
            </label>
            <label>
              Last name
              <input
                type="text"
                value={form.lastName}
                disabled={isSearchingNames}
                onChange={changePersonName('lastName')}
              />
            </label>
            <label>
              Third name (patronymic)
              <input type="text" value={form.thirdName} onChange={changeInput('thirdName')} />
            </label>
            <label>
              Gender
              <select value={form.gender} onChange={changeInput('gender')}>
                <option value="male">Male</option>
                <option value="female">Female</option>
              </select>
            </label>
            {form.gender === 'female' && (
              <label>
                Maiden name
                <input type="text" value={form.maidenName} onChange={changeInput('maidenName')} />
              </label>
            )}
            <div className="person-action-token-field person-action-wide">
              <div className="person-action-token-heading">
                <label htmlFor={nameTokensId}>Also known as</label>
                <label className="person-action-checkbox" title="Also matches people whose first name is one of these tokens">
                  <input
                    type="checkbox"
                    checked={form.shareNameTokens}
                    onChange={(event) => change('shareNameTokens')(event.target.checked)}
                  />
                  Share with matching first names
                </label>
              </div>
              <input
                id={nameTokensId}
                type="text"
                value={form.nameTokens}
                placeholder="Саша, Санька"
                onChange={changeInput('nameTokens')}
              />
            </div>
            <PersonDateField label="Birth date" value={form.birthDate} onChange={change('birthDate')} />
            <PersonDateField label="End date" value={form.endDate} onChange={change('endDate')} />
            <label>
              Birthplace
              <input type="text" value={form.birthPlace} onChange={changeInput('birthPlace')} />
            </label>
            <label>
              City
              <input type="text" value={form.city} onChange={changeInput('city')} />
            </label>
            <BaptismFields
              value={{
                baptismDate: form.baptismDate,
                baptismPlace: form.baptismPlace,
                godparents: form.godparents,
              }}
              onChange={(baptism) => setForm((current) => ({ ...current, ...baptism }))}
              isSaving={isSaving}
            />
          </div>
          {error && <p className="person-action-error">{error}</p>}
          <div className="person-action-footer">
            <button type="button" onClick={onClose} className="person-action-cancel" disabled={isScanningNetwork}>
              Cancel
            </button>
            <button type="submit" className="person-action-save" disabled={isSaving || isLoadingProfile || isScanningNetwork}>
              {isSaving ? 'Saving...' : 'Save'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}

NewPersonModal.propTypes = {
  onClose: PropTypes.func.isRequired,
  onCreated: PropTypes.func.isRequired,
  onImported: PropTypes.func.isRequired,
};

export default NewPersonModal;
