import { useEffect, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import { isInstagramProfileUrl } from './instagramLink';
import { matchLabel, rankMatches } from './faceSearch';
import { faceDescriptorFor } from './faceRecognition';
import { indexPersonFaces } from './indexPersonFaces';
import { useDismissOnOutsideClick } from './useDismissOnOutsideClick';

const requestError = (error, fallback) => error.response?.data?.error || fallback;

const imageFromClipboard = (event) => Array.from(event.clipboardData?.items || [])
  .find((item) => item.type.startsWith('image/'))
  ?.getAsFile();

function PhotoSearchModal({ onClose, onOpenPerson }) {
  const modalRef = useRef(null);
  const [instagramUrl, setInstagramUrl] = useState('');
  const [queryPreview, setQueryPreview] = useState('');
  const [status, setStatus] = useState('idle');
  const [progress, setProgress] = useState({ done: 0, total: 0 });
  const [matches, setMatches] = useState([]);
  const [error, setError] = useState('');
  const [openingPersonId, setOpeningPersonId] = useState(null);

  useDismissOnOutsideClick(true, modalRef, onClose);

  useEffect(() => () => {
    if (queryPreview) {
      URL.revokeObjectURL(queryPreview);
    }
  }, [queryPreview]);

  const isBusy = !['idle', 'done', 'noFace'].includes(status);

  const search = async (photo) => {
    setError('');
    setMatches([]);
    setQueryPreview(URL.createObjectURL(photo));
    try {
      setStatus('readingPhoto');
      const queryDescriptor = await faceDescriptorFor(photo);
      if (!queryDescriptor) {
        setStatus('noFace');
        return;
      }
      setStatus('indexing');
      const { data: faces } = await axios.get('/api/faces');
      const indexedFaces = await indexPersonFaces(faces, setProgress);
      setMatches(rankMatches(queryDescriptor, indexedFaces));
      setStatus('done');
    } catch (searchError) {
      setError(requestError(searchError, 'Photo search failed.'));
      setStatus('idle');
    }
  };

  const searchByInstagram = async (link) => {
    const trimmed = link.trim();
    if (!trimmed || isBusy) {
      return;
    }
    if (!isInstagramProfileUrl(trimmed)) {
      setError('Paste an Instagram profile link, like https://www.instagram.com/username.');
      return;
    }
    try {
      setError('');
      setStatus('loadingInstagram');
      const { data: photo } = await axios.get('/api/instagram_photo', {
        params: { url: trimmed },
        responseType: 'blob',
      });
      await search(photo);
    } catch (loadError) {
      const message = loadError.response?.data instanceof Blob
        ? JSON.parse(await loadError.response.data.text()).error
        : null;
      setError(message || 'Failed to load the Instagram photo.');
      setStatus('idle');
    }
  };

  const handleInstagramPaste = (event) => {
    const pasted = event.clipboardData.getData('text');
    if (!isInstagramProfileUrl(pasted)) {
      return;
    }
    event.preventDefault();
    setInstagramUrl(pasted.trim());
    searchByInstagram(pasted);
  };

  const handlePhotoPaste = (event) => {
    const photo = imageFromClipboard(event);
    if (photo && !isBusy) {
      event.preventDefault();
      search(photo);
    }
  };

  const openPerson = async (personId) => {
    setOpeningPersonId(personId);
    try {
      await onOpenPerson(personId);
    } catch (openError) {
      setError(requestError(openError, 'Could not open this person.'));
      setOpeningPersonId(null);
    }
  };

  const statusText = {
    loadingInstagram: 'Loading the Instagram photo...',
    readingPhoto: 'Looking for a face in the photo...',
    indexing: `Preparing photos ${progress.done} / ${progress.total}...`,
    noFace: 'No clear face in this photo. Try a closer photo where the face is larger.',
  }[status];

  return (
    <div className="person-action-overlay" role="dialog" aria-modal="true">
      <div className="person-action-modal" ref={modalRef}>
        <div className="person-action-header">
          <div>
            <span className="person-action-kicker">Family tree</span>
            <h3>Find person</h3>
          </div>
          <button type="button" onClick={onClose} aria-label="Close">
            ✕
          </button>
        </div>
        <div className="person-action-form">
          <div className="person-action-fields">
            <label className="person-action-wide">
              Instagram profile link
              <input
                type="url"
                value={instagramUrl}
                placeholder="Paste a profile link to find this person"
                disabled={isBusy}
                onChange={(event) => setInstagramUrl(event.target.value)}
                onPaste={handleInstagramPaste}
                onKeyDown={(event) => {
                  if (event.key === 'Enter') {
                    event.preventDefault();
                    searchByInstagram(instagramUrl);
                  }
                }}
                autoFocus
              />
            </label>
            <div className="avatar-paste person-action-wide" tabIndex={0} onPaste={handlePhotoPaste}>
              <p>Or click here and paste a photo, or choose a file.</p>
              <input
                type="file"
                accept="image/*"
                aria-label="Photo to search for"
                disabled={isBusy}
                onChange={(event) => {
                  const photo = event.target.files?.[0];
                  event.target.value = '';
                  if (photo) {
                    search(photo);
                  }
                }}
              />
            </div>
          </div>
          {queryPreview && (
            <div className="photo-preview">
              <img src={queryPreview} alt="Photo being searched for" />
              {statusText && <p>{statusText}</p>}
            </div>
          )}
          {error && <p className="person-action-error">{error}</p>}
          {status === 'done' && (
            matches.length ? (
              <ul className="photo-search-results">
                {matches.map((match) => (
                  <li key={match.person_id}>
                    <img src={match.avatar_url} alt={match.name} />
                    <div>
                      <strong>{match.name}</strong>
                      <span>{matchLabel(match.distance)}</span>
                    </div>
                    <button
                      type="button"
                      onClick={() => openPerson(match.person_id)}
                      disabled={openingPersonId !== null}
                    >
                      {openingPersonId === match.person_id ? 'Opening...' : 'Open tree'}
                    </button>
                  </li>
                ))}
              </ul>
            ) : (
              <p className="person-action-note">No matching faces among the people&apos;s photos.</p>
            )
          )}
        </div>
      </div>
    </div>
  );
}

PhotoSearchModal.propTypes = {
  onClose: PropTypes.func.isRequired,
  onOpenPerson: PropTypes.func.isRequired,
};

export default PhotoSearchModal;
