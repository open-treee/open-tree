import { useEffect, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';

function PersonNameTokens({ personId }) {
  const [isOpen, setIsOpen] = useState(false);
  const [tokenData, setTokenData] = useState(null);
  const [names, setNames] = useState('');
  const [isSaving, setIsSaving] = useState(false);
  const [error, setError] = useState('');
  const path = `/api/people/${personId}/name_tokens`;

  useEffect(() => {
    if (!isOpen || tokenData) return undefined;

    const controller = new AbortController();
    setError('');
    axios.get(path, { signal: controller.signal })
      .then(({ data }) => setTokenData(data))
      .catch((requestError) => {
        if (!controller.signal.aborted) {
          setError(requestError.response?.data?.error || 'Could not load name tokens. Close and reopen this section to retry.');
        }
      });
    return () => controller.abort();
  }, [isOpen, path, tokenData]);

  const addTokens = async (event) => {
    event.preventDefault();
    if (!tokenData || !names.trim() || isSaving) return;

    setIsSaving(true);
    setError('');
    try {
      const { data } = await axios.post(path, { names });
      setTokenData((current) => ({ ...current, name_tokens: data.name_tokens }));
      setNames('');
    } catch (requestError) {
      setError(requestError.response?.data?.error || 'Could not save name tokens.');
    } finally {
      setIsSaving(false);
    }
  };

  return (
    <details className="person-editor-name-tokens" onToggle={(event) => setIsOpen(event.currentTarget.open)}>
      <summary>Also known as</summary>
      <form className="person-action-form" onSubmit={addTokens}>
        <p className="person-action-note" role="status">
          {tokenData ? (tokenData.name_tokens.join(', ') || 'No name tokens yet.') : !error && 'Loading name tokens…'}
        </p>
        <div className="person-editor-name-token-input">
          <label>
            Name tokens
            <input
              type="text"
              value={names}
              placeholder="Саша, Санька"
              onChange={(event) => setNames(event.target.value)}
              disabled={!tokenData || isSaving}
              required
            />
          </label>
          <button type="submit" className="import-modal-primary" disabled={!tokenData || !names.trim() || isSaving}>
            {isSaving ? 'Adding…' : 'Add'}
          </button>
        </div>
        {error && <p className="person-action-error" role="alert">{error}</p>}
      </form>
    </details>
  );
}

PersonNameTokens.propTypes = {
  personId: PropTypes.string.isRequired,
};

export default PersonNameTokens;
