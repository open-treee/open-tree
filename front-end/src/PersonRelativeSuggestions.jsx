import { useEffect, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import PersonAvatar from './PersonAvatar';

// Possible parents and siblings found by the background search. Nothing changes until one is accepted.
function PersonRelativeSuggestions({ personId, onAccepted }) {
  const [data, setData] = useState(null);
  const [busyId, setBusyId] = useState(null);
  const [error, setError] = useState('');
  const path = `/api/people/${personId}/relative_suggestions`;

  useEffect(() => {
    const controller = new AbortController();
    axios.get(path, { signal: controller.signal })
      .then(({ data: response }) => setData(response))
      .catch(() => {});
    return () => controller.abort();
  }, [path]);

  const decide = async (suggestion, status) => {
    setBusyId(suggestion.id);
    setError('');
    try {
      const { data: response } = await axios.patch(`${path}/${suggestion.id}`, { status });
      setData((current) => ({ ...current, relative_suggestions: response.relative_suggestions }));
      if (status === 'accepted') await onAccepted();
    } catch (requestError) {
      setError(requestError.response?.data?.error || 'Could not save this decision.');
    } finally {
      setBusyId(null);
    }
  };

  if (!data?.relative_suggestions?.length) return null;

  return (
    <section className="person-relative-suggestions" aria-label="Possible relatives">
      <h4>Possible relatives</h4>
      <p className="person-action-note">Found by name, patronymic and age. Check before accepting.</p>
      <ul>
        {data.relative_suggestions.map((suggestion) => (
          <li key={suggestion.id}>
            <a href={`?person=${suggestion.candidate.id}&edit=1`}>
              <PersonAvatar url={suggestion.candidate.avatar_url} name={suggestion.candidate.name} />
              <span>
                <strong>{suggestion.relation}</strong>
                {': '}
                {suggestion.candidate.name}
                {suggestion.candidate.birth_date && ` (${suggestion.candidate.birth_date})`}
              </span>
            </a>
            <small title={suggestion.reasons.join('\n')}>{suggestion.reasons.join(' · ')}</small>
            <div className="person-relative-suggestion-actions">
              <button type="button" disabled={busyId !== null} onClick={() => decide(suggestion, 'accepted')}>
                Accept
              </button>
              <button type="button" disabled={busyId !== null} onClick={() => decide(suggestion, 'rejected')}>
                Reject
              </button>
            </div>
          </li>
        ))}
      </ul>
      {error && <p className="person-action-error" role="alert">{error}</p>}
    </section>
  );
}

PersonRelativeSuggestions.propTypes = {
  personId: PropTypes.string.isRequired,
  onAccepted: PropTypes.func.isRequired,
};

export default PersonRelativeSuggestions;
