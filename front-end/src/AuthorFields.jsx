import { useEffect, useState } from 'react';
import PropTypes from 'prop-types';
import { personName } from './avatarInitials';
import axios from './axiosConfig';
import PersonAvatar from './PersonAvatar';
import PersonFacts from './PersonFacts';
import PersonSearch from './PersonSearch';
import { photoFileTypes } from './photoFiles';

const avatarSize = 44;

function AuthorFields({ prefix, label, isSaving, onReadyChange, onChoose }) {
  const [person, setPerson] = useState(null);
  const [isInTree, setIsInTree] = useState(true);
  const [authors, setAuthors] = useState(null);
  const [authorId, setAuthorId] = useState('');
  const [hasFailed, setHasFailed] = useState(false);
  const isReady = Boolean(isInTree ? person : authors);

  useEffect(() => {
    if (isInTree) return undefined;

    const controller = new AbortController();
    axios.get('/api/authors', { signal: controller.signal })
      .then(({ data }) => setAuthors(data))
      .catch(() => {
        if (!controller.signal.aborted) setHasFailed(true);
      });
    return () => controller.abort();
  }, [isInTree]);

  useEffect(() => onReadyChange(isReady), [isReady, onReadyChange]);

  const choosePerson = (chosen) => {
    setPerson(chosen);
    onChoose?.();
  };

  const switchSource = () => {
    setPerson(null);
    setHasFailed(false);
    setIsInTree(!isInTree);
  };

  return (
    <>
      {person && (
        <div className="photo-comment-author">
          <input type="hidden" name={`${prefix}[person_id]`} value={person.id} />
          <PersonAvatar url={person.avatar_url} name={personName(person)} size={avatarSize} />
          <span>
            <strong>{personName(person)}{person.maiden_name && ` (${person.maiden_name})`}</strong>
            <PersonFacts person={person} />
          </span>
          <button type="button" className="photo-panel-link" onClick={() => setPerson(null)}>Change</button>
        </div>
      )}
      {isInTree && !person && <PersonSearch label={label} isSaving={isSaving} onSelect={choosePerson} />}
      {!isInTree && authors && (
        <>
          <label>
            Author
            <select name={`${prefix}[author_id]`} value={authorId} onChange={(event) => setAuthorId(event.target.value)}>
              <option value="">New author</option>
              {authors.map((author) => <option key={author.id} value={author.id}>{author.name}</option>)}
            </select>
          </label>
          {!authorId && (
            <>
              <div className="person-action-fields">
                <label>First name<input name={`${prefix}[author][first_name]`} required /></label>
                <label>Last name<input name={`${prefix}[author][last_name]`} required /></label>
              </div>
              <label>
                Profile link (optional)
                <input name={`${prefix}[author][profile_url]`} type="url" placeholder="https://www.facebook.com/username" />
              </label>
              <label>Avatar (optional)<input name={`${prefix}[author][avatar]`} type="file" accept={photoFileTypes} /></label>
            </>
          )}
        </>
      )}
      {!isInTree && !authors && (
        <p className="person-action-note" role="status">
          {hasFailed ? 'Could not load authors. Try opening the form again.' : 'Loading authors…'}
        </p>
      )}
      {!person && (
        <button type="button" className="photo-panel-link photo-comment-source" onClick={switchSource}>
          {isInTree ? 'They are not in the tree' : 'Find them in the tree'}
        </button>
      )}
    </>
  );
}

AuthorFields.propTypes = {
  prefix: PropTypes.string.isRequired,
  label: PropTypes.string.isRequired,
  isSaving: PropTypes.bool.isRequired,
  onReadyChange: PropTypes.func.isRequired,
  onChoose: PropTypes.func,
};

export default AuthorFields;
