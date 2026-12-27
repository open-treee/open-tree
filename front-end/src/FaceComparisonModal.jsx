import { useEffect, useId, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import { faceDescriptorFor } from './faceRecognition';
import { faceDistance, possibleMatchDistance } from './faceSearch';
import { isInstagramProfileUrl } from './instagramLink';
import PersonAvatar from './PersonAvatar';
import { useDismissOnOutsideClick } from './useDismissOnOutsideClick';

const DISTANCE_PRECISION = 3;
const PERSON_ID_SUFFIX_LENGTH = 6;
const SELECTED_PERSON_AVATAR_SIZE = 22;
const PERSON_OPTION_AVATAR_SIZE = 28;
const FIRST_PERSON_INDEX = 0;
const NEXT_PERSON_INDEX = 1;
const PREVIOUS_PERSON_INDEX = -1;
const requestError = async (error) => {
  let responseData = error.response?.data;
  if (responseData instanceof Blob) {
    try {
      responseData = JSON.parse(await responseData.text());
    } catch {
      return 'Could not compare these photos.';
    }
  }
  return responseData?.error || 'Could not compare these photos.';
};

function FaceComparisonModal({ onClose }) {
  const modalRef = useRef(null);
  const instagramLinkId = useId();
  const personSelectId = useId();
  const personListboxId = useId();
  const [people, setPeople] = useState([]);
  const [selectedPersonId, setSelectedPersonId] = useState('');
  const [isPersonSelectOpen, setIsPersonSelectOpen] = useState(false);
  const [personQuery, setPersonQuery] = useState('');
  const [activePersonIndex, setActivePersonIndex] = useState(FIRST_PERSON_INDEX);
  const [instagramUrl, setInstagramUrl] = useState('');
  const [photos, setPhotos] = useState(null);
  const [photoPreviews, setPhotoPreviews] = useState(null);
  const [distance, setDistance] = useState(null);
  const [error, setError] = useState('');
  const [isLoadingPeople, setIsLoadingPeople] = useState(true);
  const [isComparing, setIsComparing] = useState(false);
  const selectedPerson = people.find(({ person_id: id }) => id === selectedPersonId);
  const normalizedPersonQuery = personQuery.trim().toLocaleLowerCase();
  const filteredPeople = people.filter((person) => (
    `${person.name} ${person.person_id}`.toLocaleLowerCase().includes(normalizedPersonQuery)
  ));

  useDismissOnOutsideClick(!isComparing, modalRef, onClose);

  useEffect(() => {
    let isMounted = true;
    axios.get('/api/faces')
      .then(({ data }) => {
        if (isMounted) {
          setPeople(data);
        }
      })
      .catch(async (loadError) => {
        if (isMounted) {
          setError(await requestError(loadError));
        }
      })
      .finally(() => {
        if (isMounted) {
          setIsLoadingPeople(false);
        }
      });
    return () => {
      isMounted = false;
    };
  }, []);

  useEffect(() => {
    if (!photos) {
      setPhotoPreviews(null);
      return undefined;
    }
    const instagramPreview = URL.createObjectURL(photos.instagram);
    const personPreview = URL.createObjectURL(photos.person);
    setPhotoPreviews({ instagram: instagramPreview, person: personPreview });
    return () => {
      URL.revokeObjectURL(instagramPreview);
      URL.revokeObjectURL(personPreview);
    };
  }, [photos]);

  const clearResult = () => {
    setDistance(null);
    setPhotos(null);
    setError('');
  };

  const openPersonSelect = () => {
    if (isLoadingPeople || people.length === 0 || isPersonSelectOpen) {
      return;
    }
    setIsPersonSelectOpen(true);
    setPersonQuery('');
    setActivePersonIndex(FIRST_PERSON_INDEX);
  };

  const closePersonSelect = () => {
    setIsPersonSelectOpen(false);
    setPersonQuery('');
    setActivePersonIndex(FIRST_PERSON_INDEX);
  };

  const selectPerson = (person) => {
    setSelectedPersonId(person.person_id);
    closePersonSelect();
    clearResult();
  };

  const handlePersonSelectBlur = (event) => {
    if (!event.currentTarget.contains(event.relatedTarget)) {
      closePersonSelect();
    }
  };

  const handlePersonSelectKeyDown = (event) => {
    if (event.key === 'Escape') {
      closePersonSelect();
      return;
    }
    if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      event.preventDefault();
      if (!isPersonSelectOpen) {
        openPersonSelect();
        return;
      }
      const direction = event.key === 'ArrowDown' ? NEXT_PERSON_INDEX : PREVIOUS_PERSON_INDEX;
      setActivePersonIndex((index) => Math.max(
        FIRST_PERSON_INDEX,
        Math.min(filteredPeople.length - NEXT_PERSON_INDEX, index + direction),
      ));
      return;
    }
    if (event.key === 'Enter' && isPersonSelectOpen) {
      event.preventDefault();
      if (filteredPeople[activePersonIndex]) {
        selectPerson(filteredPeople[activePersonIndex]);
      }
    }
  };

  const comparePhotos = async (event) => {
    event.preventDefault();
    clearResult();
    if (!isInstagramProfileUrl(instagramUrl)) {
      setError('Paste a valid Instagram profile link.');
      return;
    }
    if (!selectedPerson) {
      setError('Choose a person with an avatar.');
      return;
    }

    setIsComparing(true);
    try {
      const [instagramResponse, personResponse] = await Promise.all([
        axios.get('/api/instagram_photo', { params: { url: instagramUrl.trim() }, responseType: 'blob' }),
        axios.get(selectedPerson.avatar_url, { responseType: 'blob' }),
      ]);
      setPhotos({ instagram: instagramResponse.data, person: personResponse.data });
      const [instagramDescriptor, personDescriptor] = await Promise.all([
        faceDescriptorFor(instagramResponse.data),
        faceDescriptorFor(personResponse.data),
      ]);
      if (!instagramDescriptor || !personDescriptor) {
        const missingFaces = [
          !instagramDescriptor && 'the Instagram photo',
          !personDescriptor && selectedPerson.name,
        ].filter(Boolean);
        setError(`No clear face was found in ${missingFaces.join(' and ')}.`);
        return;
      }
      setDistance(faceDistance(instagramDescriptor, personDescriptor));
    } catch (compareError) {
      setError(await requestError(compareError));
    } finally {
      setIsComparing(false);
    }
  };

  return (
    <div className="person-action-overlay" role="dialog" aria-modal="true">
      <div className="person-action-modal" ref={modalRef}>
        <div className="person-action-header">
          <div>
            <span className="person-action-kicker">Settings</span>
            <h3>Face comparison test</h3>
          </div>
          <button type="button" onClick={onClose} aria-label="Close" disabled={isComparing}>
            ✕
          </button>
        </div>
        <form className="person-action-form" onSubmit={comparePhotos}>
          <div className="person-action-fields">
            <label className="person-action-wide" htmlFor={instagramLinkId}>
              Instagram profile link
              <input
                id={instagramLinkId}
                type="url"
                value={instagramUrl}
                placeholder="https://www.instagram.com/username/"
                disabled={isComparing}
                onChange={(event) => {
                  setInstagramUrl(event.target.value);
                  clearResult();
                }}
              />
            </label>
            <label className="person-action-wide" htmlFor={personSelectId}>
              Person from the family tree
              <div
                className={`family-tree-select family-tree-select--picker${selectedPerson && !isPersonSelectOpen ? ' has-avatars' : ''}`}
                onBlur={handlePersonSelectBlur}
              >
                {selectedPerson && !isPersonSelectOpen && (
                  <span className="family-tree-select-selected-avatars" aria-hidden="true">
                    <PersonAvatar
                      url={selectedPerson.avatar_url}
                      name={selectedPerson.name}
                      size={SELECTED_PERSON_AVATAR_SIZE}
                    />
                  </span>
                )}
                <input
                  id={personSelectId}
                  type="text"
                  role="combobox"
                  aria-autocomplete="list"
                  aria-controls={personListboxId}
                  aria-expanded={isPersonSelectOpen}
                  aria-activedescendant={isPersonSelectOpen && filteredPeople[activePersonIndex]
                    ? `${personListboxId}-option-${activePersonIndex}`
                    : undefined}
                  className="family-tree-select-input"
                  value={isPersonSelectOpen
                    ? personQuery
                    : selectedPerson
                      ? `${selectedPerson.name} · ${selectedPerson.person_id.slice(-PERSON_ID_SUFFIX_LENGTH)}`
                      : ''}
                  placeholder={isLoadingPeople ? 'Loading people...' : 'Choose a person'}
                  disabled={isLoadingPeople || isComparing || people.length === 0}
                  onFocus={openPersonSelect}
                  onClick={openPersonSelect}
                  onChange={(event) => {
                    setPersonQuery(event.target.value);
                    setIsPersonSelectOpen(true);
                    setActivePersonIndex(FIRST_PERSON_INDEX);
                    clearResult();
                  }}
                  onKeyDown={handlePersonSelectKeyDown}
                />
                <span className="family-tree-select-arrow" aria-hidden="true">⌄</span>
                {isPersonSelectOpen && (
                  <div
                    id={personListboxId}
                    className="family-tree-select-options"
                    role="listbox"
                    onMouseDown={(event) => event.preventDefault()}
                  >
                    {filteredPeople.length ? filteredPeople.map((person, index) => (
                      <button
                        type="button"
                        id={`${personListboxId}-option-${index}`}
                        role="option"
                        aria-selected={person.person_id === selectedPersonId}
                        className={`family-tree-select-option${index === activePersonIndex ? ' is-active' : ''}`}
                        key={person.person_id}
                        onMouseEnter={() => setActivePersonIndex(index)}
                        onClick={() => selectPerson(person)}
                      >
                        <PersonAvatar
                          url={person.avatar_url}
                          name={person.name}
                          size={PERSON_OPTION_AVATAR_SIZE}
                        />
                        <span>
                          {person.name} · {person.person_id.slice(-PERSON_ID_SUFFIX_LENGTH)}
                        </span>
                      </button>
                    )) : (
                      <p className="family-tree-select-empty">No matching people</p>
                    )}
                  </div>
                )}
              </div>
            </label>
          </div>
          <p className="person-action-note">
            Lower distance means closer face descriptors. The current match threshold is {possibleMatchDistance}.
            This test does not save photos or change people.
          </p>
          {isLoadingPeople && <p className="person-action-note">Loading people with avatars...</p>}
          {!isLoadingPeople && people.length === 0 && (
            <p className="person-action-note">No active people with avatars are available to compare.</p>
          )}
          {isComparing && <p className="person-action-note" role="status">Comparing faces...</p>}
          {photoPreviews && selectedPerson && (
            <div className="face-comparison-previews">
              <div className="photo-preview">
                <img src={photoPreviews.instagram} alt="Instagram profile" />
                <p>Instagram profile</p>
              </div>
              <div className="photo-preview">
                <img src={photoPreviews.person} alt={selectedPerson.name} />
                <p>{selectedPerson.name}</p>
              </div>
            </div>
          )}
          {distance !== null && (
            <div className="face-comparison-result" role="status">
              <strong>Distance: {distance.toFixed(DISTANCE_PRECISION)}</strong>
              <span>
                {distance <= possibleMatchDistance
                  ? `Within the ${possibleMatchDistance} match threshold`
                  : `Above the ${possibleMatchDistance} match threshold`}
              </span>
            </div>
          )}
          {error && <p className="person-action-error" role="alert">{error}</p>}
          <div className="person-action-footer">
            <button type="button" onClick={onClose} className="person-action-cancel" disabled={isComparing}>
              Close
            </button>
            <button type="submit" className="person-action-save" disabled={isLoadingPeople || isComparing || !selectedPerson}>
              {isComparing ? 'Comparing...' : 'Compare photos'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
}

FaceComparisonModal.propTypes = {
  onClose: PropTypes.func.isRequired,
};

export default FaceComparisonModal;
