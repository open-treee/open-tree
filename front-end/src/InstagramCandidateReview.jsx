import { useCallback, useEffect, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import { faceDescriptorFor } from './faceRecognition';
import { indexPersonFaces } from './indexPersonFaces';
import { rankMatches } from './faceSearch';
import { isInstagramProfileUrl } from './instagramLink';

const PROGRESS_START = 0;
const NEXT_COUNT = 1;
const FIRST_MATCH_LIMIT = 1;
const SCANNING_STATES = ['scanning', 'indexing', 'checkingPhotos'];
const PHOTO_EXTENSIONS = { 'image/jpeg': 'jpg', 'image/png': 'png', 'image/webp': 'webp' };
const REVIEW_REASONS = {
  missingPhoto: 'Instagram did not provide a profile photo, so the face could not be checked.',
  unavailablePhoto: 'The profile photo could not be loaded, so the face could not be checked.',
  recognitionFailed: 'The photo was saved, but face recognition could not check it.',
  noFace: 'No face was detected in the profile photo. Review it manually before adding.',
  incompleteIndex: 'Some existing family photos could not be checked, so this result is inconclusive.',
};

const requestError = (error, fallback) => error.response?.data?.error || fallback;
const projectPath = (projectId) => `/api/instagram_candidate_projects/${projectId}`;

function InstagramCandidateReview({ profileUrl, onImported, onScanningChange }) {
  const [networkStatus, setNetworkStatus] = useState('idle');
  const [networkProgress, setNetworkProgress] = useState({ done: PROGRESS_START, total: PROGRESS_START });
  const [networkMessage, setNetworkMessage] = useState('');
  const [networkError, setNetworkError] = useState('');
  const [project, setProject] = useState(null);
  const [savedProjects, setSavedProjects] = useState([]);
  const [showSavedProjects, setShowSavedProjects] = useState(false);
  const isScanning = SCANNING_STATES.includes(networkStatus);

  useEffect(() => {
    onScanningChange(isScanning);
  }, [isScanning, onScanningChange]);

  const loadSavedProjects = useCallback(async () => {
    try {
      const { data } = await axios.get('/api/instagram_candidate_projects');
      setSavedProjects(data);
    } catch (error) {
      setNetworkError(requestError(error, 'Could not load saved Instagram projects.'));
    }
  }, []);

  useEffect(() => {
    loadSavedProjects();
  }, [loadSavedProjects]);

  const updateCandidate = (candidate) => {
    setProject((current) => current && ({
      ...current,
      candidates: current.candidates.map((item) => (item.id === candidate.id ? candidate : item)),
    }));
  };

  const persistReview = async (projectId, candidate, review, profilePhoto) => {
    const formData = new FormData();
    Object.entries(review).forEach(([key, value]) => {
      if (value === undefined || value === null) {
        return;
      }
      if (key === 'face_descriptor') {
        value.forEach((number) => formData.append('candidate[face_descriptor][]', String(number)));
      } else {
        formData.append(`candidate[${key}]`, String(value));
      }
    });
    if (profilePhoto) {
      const extension = PHOTO_EXTENSIONS[profilePhoto.type] || 'jpg';
      const photoFile = new File([profilePhoto], `instagram-${candidate.username}.${extension}`, {
        type: profilePhoto.type,
      });
      formData.append('candidate[profile_photo]', photoFile);
    }

    const { data } = await axios.patch(`${projectPath(projectId)}/people/${candidate.id}`, formData);
    updateCandidate(data);
    return data;
  };

  const reviewCandidate = async (projectId, candidate, indexedFaces, allFacesIndexed, distanceLimit) => {
    if (!candidate.profile_pic_url) {
      return persistReview(projectId, candidate, {
        review_status: 'uncheckable',
        review_reason: REVIEW_REASONS.missingPhoto,
      });
    }

    let photoResponse;
    try {
      photoResponse = await axios.get('/api/instagram_network/photo', {
        params: { url: candidate.profile_pic_url },
        responseType: 'blob',
      });
    } catch {
      return persistReview(projectId, candidate, {
        review_status: 'uncheckable',
        review_reason: REVIEW_REASONS.unavailablePhoto,
      });
    }

    let descriptor;
    try {
      descriptor = await faceDescriptorFor(photoResponse.data);
    } catch {
      return persistReview(projectId, candidate, {
        review_status: 'uncheckable',
        review_reason: REVIEW_REASONS.recognitionFailed,
      }, photoResponse.data);
    }

    if (!descriptor) {
      return persistReview(projectId, candidate, {
        review_status: 'no_face',
        review_reason: REVIEW_REASONS.noFace,
      }, photoResponse.data);
    }

    const [match] = rankMatches(descriptor, indexedFaces, FIRST_MATCH_LIMIT, distanceLimit);
    if (match) {
      const distance = Number(match.distance.toFixed(3));
      const matchedName = match.candidate_username
        ? `another scanned profile (@${match.candidate_username})`
        : match.name;
      return persistReview(projectId, candidate, {
        review_status: 'duplicate',
        review_reason: `Possible face match with ${matchedName}: distance ${distance} is within the ${distanceLimit} limit.`,
        face_distance: distance,
        matched_person_uuid: match.person_id,
        face_descriptor: descriptor,
      }, photoResponse.data);
    }

    indexedFaces.push({ descriptor, name: `${candidate.first_name} ${candidate.last_name}`, candidate_username: candidate.username });
    if (!allFacesIndexed) {
      return persistReview(projectId, candidate, {
        review_status: 'uncheckable',
        review_reason: REVIEW_REASONS.incompleteIndex,
        face_descriptor: descriptor,
      }, photoResponse.data);
    }

    return persistReview(projectId, candidate, {
      review_status: 'ready',
      review_reason: `Known surname; no face match was found within the ${distanceLimit} limit.`,
      face_descriptor: descriptor,
    }, photoResponse.data);
  };

  const scanInstagramNetwork = async () => {
    const link = profileUrl.trim();
    if (!isInstagramProfileUrl(link) || isScanning) {
      setNetworkError('Paste an Instagram profile link before searching its followers and following.');
      return;
    }

    setNetworkStatus('scanning');
    setNetworkProgress({ done: PROGRESS_START, total: PROGRESS_START });
    setNetworkMessage('');
    setNetworkError('');

    try {
      const { data: scan } = await axios.post('/api/instagram_network/scan', { url: link });
      setProject(scan.project);
      setNetworkMessage('');
      await loadSavedProjects();
      if (!scan.project.candidates.length) {
        setNetworkMessage('No new profiles to review. Matching accounts may already be in the family tree. This scan is saved.');
        setNetworkStatus('done');
        return;
      }

      setNetworkStatus('indexing');
      const { data: faces } = await axios.get('/api/faces', { params: { include_deleted: true } });
      const indexedFaces = await indexPersonFaces(faces, setNetworkProgress);
      const allFacesIndexed = indexedFaces.every((face) => face.indexed);

      setNetworkStatus('checkingPhotos');
      setNetworkProgress({ done: PROGRESS_START, total: scan.project.candidates.length });
      for (const [index, candidate] of scan.project.candidates.entries()) {
        await reviewCandidate(scan.project.id, candidate, indexedFaces, allFacesIndexed, scan.face_distance_limit);
        setNetworkProgress({ done: index + NEXT_COUNT, total: scan.project.candidates.length });
      }
      setNetworkMessage('Review each profile below. Nothing is added to the family tree until you choose Add.');
      setNetworkStatus('done');
      await loadSavedProjects();
    } catch (scanError) {
      setNetworkError(requestError(scanError, 'Could not scan Instagram followers and following.'));
      setNetworkStatus('error');
    }
  };

  const openProject = async (projectId) => {
    setNetworkError('');
    try {
      const { data } = await axios.get(projectPath(projectId));
      setProject(data);
      setShowSavedProjects(false);
      setNetworkMessage('');
    } catch (error) {
      setNetworkError(requestError(error, 'Could not load this Instagram project.'));
    }
  };

  const addCandidate = async (candidate) => {
    const saveAvatar = candidate.photo_url && window.confirm(
      `Save the Instagram photo for ${candidate.first_name} ${candidate.last_name} as their family tree avatar?`,
    );
    try {
      await axios.post(
        `${projectPath(project.id)}/people/${candidate.id}/add_to_tree`,
        { save_avatar: Boolean(saveAvatar) },
      );
      await openProject(project.id);
      await onImported();
      await loadSavedProjects();
    } catch (error) {
      setNetworkError(requestError(error, 'Could not add this person to the family tree.'));
    }
  };

  const removeCandidate = async (candidate) => {
    try {
      await axios.delete(`${projectPath(project.id)}/people/${candidate.id}`);
      setProject((current) => ({
        ...current,
        candidate_count: current.candidate_count - NEXT_COUNT,
        candidates: current.candidates.filter((item) => item.id !== candidate.id),
      }));
      await loadSavedProjects();
    } catch (error) {
      setNetworkError(requestError(error, 'Could not remove this profile from the project.'));
    }
  };

  return (
    <div className="instagram-candidate-review">
      <button
        type="button"
        onClick={scanInstagramNetwork}
        disabled={isScanning || !isInstagramProfileUrl(profileUrl)}
      >
        {networkStatus === 'scanning' ? 'Scanning followers and following...' : 'Find people with known surnames'}
      </button>
      <span>Public lists only. Full pagination needs a paid Apify plan; per-result charges may apply.</span>
      {SCANNING_STATES.includes(networkStatus) && (
        <span role="status">
          {networkStatus === 'indexing' ? 'Preparing existing avatars' : networkStatus === 'checkingPhotos' ? 'Reviewing profile photos' : 'Starting scan'}
          {networkStatus !== 'scanning' && ` ${networkProgress.done} / ${networkProgress.total}`}
        </span>
      )}
      {networkMessage && <span role="status">{networkMessage}</span>}
      {networkError && <span className="person-action-error" role="alert">{networkError}</span>}

      {savedProjects.length > 0 && (
        <div className="instagram-candidate-saved-projects">
          <button type="button" onClick={() => setShowSavedProjects((current) => !current)}>
            {showSavedProjects ? 'Hide saved projects' : `Review saved projects (${savedProjects.length})`}
          </button>
          {showSavedProjects && (
            <ul>
              {savedProjects.map((savedProject) => (
                <li key={savedProject.id}>
                  <button type="button" onClick={() => openProject(savedProject.id)}>
                    @{savedProject.source_username} · {savedProject.pending_count} to review · {savedProject.candidate_count} profiles
                  </button>
                </li>
              ))}
            </ul>
          )}
        </div>
      )}

      {project && (
        <section className="instagram-candidate-project" aria-label="Instagram candidate review">
          <header>
            <strong>Project for @{project.source_username}</strong>
            <span>{project.candidate_count} profiles</span>
          </header>
          {project.candidates.length === 0 ? (
            <p className="person-action-note">This project has no remaining profiles to review.</p>
          ) : (
            <ul>
              {project.candidates.map((candidate) => {
                const isAdded = candidate.review_status === 'added';
                const needsOverride = ['checking', 'duplicate', 'uncheckable', 'no_face'].includes(candidate.review_status);
                return (
                  <li key={candidate.id} className="instagram-candidate-card">
                    {candidate.photo_url ? (
                      <img src={candidate.photo_url} alt="" />
                    ) : (
                      <div className="instagram-candidate-placeholder" aria-hidden="true" />
                    )}
                    <div className="instagram-candidate-details">
                      <strong>{candidate.first_name} {candidate.last_name}</strong>
                      <a href={candidate.profile_url} target="_blank" rel="noreferrer">@{candidate.username}</a>
                      <span>{candidate.review_status === 'checking' ? 'Review is still pending.' : candidate.review_reason}</span>
                      {candidate.matched_person && (
                        <span className="instagram-candidate-match">
                          {candidate.matched_person.avatar_url && <img src={candidate.matched_person.avatar_url} alt="" />}
                          Possible match: {candidate.matched_person.name}
                        </span>
                      )}
                      {isAdded && <span>Added to the family tree.</span>}
                    </div>
                    <div className="instagram-candidate-actions">
                      <button type="button" disabled={isScanning || isAdded} onClick={() => addCandidate(candidate)}>
                        {isAdded ? 'Added' : needsOverride ? 'Add anyway' : 'Add person'}
                      </button>
                      <button type="button" disabled={isScanning} onClick={() => removeCandidate(candidate)}>
                        Remove
                      </button>
                    </div>
                  </li>
                );
              })}
            </ul>
          )}
        </section>
      )}
    </div>
  );
}

InstagramCandidateReview.propTypes = {
  profileUrl: PropTypes.string.isRequired,
  onImported: PropTypes.func.isRequired,
  onScanningChange: PropTypes.func.isRequired,
};

export default InstagramCandidateReview;
