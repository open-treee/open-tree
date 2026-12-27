import { useCallback, useEffect, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import { personName } from './avatarInitials';
import { filterFamilyTrees as filterByName } from './familyTreeSelection';
import { instagramUsername } from './instagramLink';
import ExistingInstagramPersonSearch from './ExistingInstagramPersonSearch';
import InstagramPersonMatches from './InstagramPersonMatches';
import PersonAvatar from './PersonAvatar';
import { usePendingInstagramMatches } from './usePendingInstagramMatches';

const QUEUE_PATH = '/api/pending_people';
const FIRST_INDEX = 0;
const INDEX_STEP = 1;
const NOT_FOUND = 404;

function PendingInstagramPeople({ onClose, onApproved, onAssigned }) {
  const dialogRef = useRef(null);
  const [queue, setQueue] = useState(null);
  const [index, setIndex] = useState(FIRST_INDEX);
  const [draft, setDraft] = useState(null);
  const [isAssigning, setIsAssigning] = useState(false);
  const [failedAvatar, setFailedAvatar] = useState(null);
  const [isLoading, setIsLoading] = useState(true);
  const [isSaving, setIsSaving] = useState(false);
  const [error, setError] = useState('');
  const [search, setSearch] = useState('');
  const candidates = queue?.candidates ?? [];
  const candidate = candidates[index];
  const name = personName(candidate);
  const candidatePath = `${QUEUE_PATH}/${candidate?.id}`;
  const matches = usePendingInstagramMatches(candidate, candidatePath);
  const canNavigate = !isSaving && !draft && !isAssigning;
  const foundCandidates = search.trim() ? filterByName(
    candidates.map((person) => ({ ...person, name: `${personName(person)} ${instagramUsername(person.instagram_url)}` })),
    search,
  ) : [];

  const loadQueue = useCallback(async (signal) => {
    setIsLoading(true);
    setError('');
    try {
      const { data } = await axios.get(QUEUE_PATH, { signal });
      setQueue(data);
    } catch (loadError) {
      if (!signal?.aborted) {
        setError(loadError.response?.data?.error || 'Could not load pending Instagram people.');
      }
    } finally {
      if (!signal?.aborted) setIsLoading(false);
    }
  }, []);

  useEffect(() => {
    const dialog = dialogRef.current;
    if (!dialog.open) dialog.showModal();
    const controller = new AbortController();
    loadQueue(controller.signal);
    return () => controller.abort();
  }, [loadQueue]);

  const moveTo = (nextIndex) => {
    setError('');
    setIndex(nextIndex);
  };

  const openCandidate = (id) => {
    moveTo(candidates.findIndex((person) => person.id === id));
    setSearch('');
  };

  const removeCandidate = () => {
    const remaining = candidates.filter(({ id }) => id !== candidate.id);
    setQueue({ ...queue, candidates: remaining });
    setIndex(Math.max(FIRST_INDEX, Math.min(index, remaining.length - INDEX_STEP)));
    setDraft(null);
    setIsAssigning(false);
  };

  const submitReview = async ({ method, url = candidatePath, data, onSuccess = removeCandidate, fallback }) => {
    if (isSaving) return;

    setIsSaving(true);
    setError('');
    try {
      const response = await axios({ method, url, data });
      await onSuccess(response.data);
    } catch (requestError) {
      if (requestError.response?.status === NOT_FOUND) removeCandidate();
      setError(requestError.response?.data?.error || fallback);
    } finally {
      setIsSaving(false);
    }
  };

  const approve = (gender) => submitReview({
    method: 'post',
    url: `${candidatePath}/approve`,
    data: { gender },
    onSuccess: () => {
      removeCandidate();
      return onApproved();
    },
    fallback: 'Could not approve this person.',
  });

  const reject = () => submitReview({ method: 'delete', fallback: 'Could not reject this person.' });

  const assign = (personUuid) => submitReview({
    method: 'post',
    url: `${candidatePath}/assign`,
    data: { person_uuid: personUuid },
    onSuccess: () => {
      removeCandidate();
      return onAssigned();
    },
    fallback: 'Could not assign this Instagram account.',
  });

  const toggleAssignment = () => {
    setError('');
    setIsAssigning((current) => !current);
  };

  const startEdit = () => {
    setError('');
    setDraft({
      first_name: candidate.first_name ?? '',
      last_name: candidate.last_name,
      gender: candidate.gender ?? '',
    });
  };

  const changeField = ({ target }) => {
    setDraft({ ...draft, [target.name]: target.value });
  };

  const cancelEdit = () => {
    setDraft(null);
    setError('');
  };

  const saveEdit = (event) => {
    event.preventDefault();
    submitReview({
      method: 'patch',
      data: { pending_person: draft },
      onSuccess: (updated) => {
        setQueue({ ...queue, candidates: candidates.map((person) => person.id === updated.id ? updated : person) });
        setDraft(null);
      },
      fallback: 'Could not save the changes.',
    });
  };

  return (
    <dialog
      ref={dialogRef}
      className="pending-instagram-people"
      aria-labelledby="pending-instagram-people-title"
      onClose={onClose}
      onCancel={(event) => { if (isSaving) event.preventDefault(); }}
    >
      <header className="pending-instagram-header">
        <h2 id="pending-instagram-people-title">Pending Instagram People</h2>
        <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={() => dialogRef.current.close()}>
          Close
        </button>
      </header>

      {isLoading && <p role="status">Loading pending people…</p>}
      {!isLoading && !queue && <button type="button" onClick={() => loadQueue()}>Try again</button>}
      {queue && !candidate && <p role="status">No pending Instagram people to review.</p>}
      {candidate && (
        <>
          <div className="pending-instagram-search import-modal-form">
            <label>
              Search pending people
              <input
                type="search"
                placeholder="Name or Instagram username"
                value={search}
                onChange={(event) => setSearch(event.target.value)}
                disabled={!canNavigate}
              />
            </label>
            {search.trim() && (foundCandidates.length ? (
              <ul className="pending-instagram-results" aria-label="Pending people found">
                {foundCandidates.map((found) => (
                  <li key={found.id}>
                    <button type="button" onClick={() => openCandidate(found.id)}>
                      <PersonAvatar url={found.avatar_url} name={personName(found)} />
                      <span>{personName(found)}</span>
                      <span>@{instagramUsername(found.instagram_url)}</span>
                    </button>
                  </li>
                ))}
              </ul>
            ) : <p role="status">No pending people match.</p>)}
          </div>
          <div className="pending-instagram-card">
            <div className="pending-instagram-photo">
              {candidate.avatar_url && failedAvatar !== candidate.id ? (
                <img key={candidate.id} src={candidate.avatar_url} alt={`Instagram avatar for ${name}`} onError={() => setFailedAvatar(candidate.id)} />
              ) : <span>No profile photo</span>}
            </div>
            <div className="pending-instagram-details">
              <h3>{name}</h3>
              <a href={candidate.instagram_url} target="_blank" rel="noreferrer">
                @{instagramUsername(candidate.instagram_url)}
              </a>
              {draft ? (
                <form className="import-modal-form" onSubmit={saveEdit}>
                  <label>
                    First name
                    <input name="first_name" value={draft.first_name} onChange={changeField} disabled={isSaving} />
                  </label>
                  <label>
                    Last name
                    <input name="last_name" value={draft.last_name} onChange={changeField} required disabled={isSaving} />
                  </label>
                  <label>
                    Gender
                    <select name="gender" value={draft.gender} onChange={changeField} disabled={isSaving}>
                      <option value="">Unspecified</option>
                      <option value="male">Male</option>
                      <option value="female">Female</option>
                    </select>
                  </label>
                  <div className="pending-instagram-actions">
                    <button type="submit" className="import-modal-primary" disabled={isSaving}>Save changes</button>
                    <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={cancelEdit}>Cancel</button>
                  </div>
                </form>
              ) : isAssigning ? (
                <ExistingInstagramPersonSearch initialQuery={candidate.last_name} onAssign={assign} onCancel={toggleAssignment} isSaving={isSaving} />
              ) : (
                <>
                  {candidate.gender && <p>Suggested gender: {candidate.gender}</p>}
                  <div className="pending-instagram-actions">
                    <button type="button" className="import-modal-primary" disabled={isSaving} onClick={() => approve('male')}>Approve male</button>
                    <button type="button" className="import-modal-primary" disabled={isSaving} onClick={() => approve('female')}>Approve female</button>
                    <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={toggleAssignment}>Already exists</button>
                    <button type="button" className="import-modal-secondary" disabled={isSaving} onClick={startEdit}>Edit</button>
                    <button type="button" className="import-modal-secondary pending-instagram-reject" disabled={isSaving} onClick={reject}>Reject</button>
                  </div>
                  {matches?.results.length > 0 && (
                    <section className="pending-instagram-suggestions" aria-label="Possible matches in the tree">
                      <h4>Possible matches in the tree</h4>
                      <InstagramPersonMatches people={matches.results} onAssign={assign} isSaving={isSaving} />
                    </section>
                  )}
                </>
              )}
            </div>
          </div>
          <nav className="pending-instagram-navigation" aria-label="Pending people navigation">
            <button type="button" className="import-modal-secondary" onClick={() => moveTo(index - INDEX_STEP)} disabled={!canNavigate || index === FIRST_INDEX}>Previous</button>
            <span role="status">{index + INDEX_STEP} of {candidates.length}</span>
            <button type="button" className="import-modal-secondary" onClick={() => moveTo(index + INDEX_STEP)} disabled={!canNavigate || index + INDEX_STEP === candidates.length}>Next</button>
          </nav>
          <div className="pending-instagram-auto-status" role="status">
            {matches?.progress && (
              <><span className="pending-instagram-spinner" aria-hidden="true" />{matches.progress}</>
            )}
            {matches?.incomplete && 'Automatic name search was incomplete.'}
            {matches && !matches.progress && !matches.incomplete && !matches.results.length && !isAssigning && (
              'No name matches found in the tree.'
            )}
          </div>
        </>
      )}
      {error && <p className="import-modal-error" role="alert">{error}</p>}
    </dialog>
  );
}

PendingInstagramPeople.propTypes = {
  onClose: PropTypes.func.isRequired,
  onApproved: PropTypes.func.isRequired,
  onAssigned: PropTypes.func.isRequired,
};

export default PendingInstagramPeople;
