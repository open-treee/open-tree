import { useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import { personPagePath } from './familyTreeSelection';
import PersonSearch from './PersonSearch';
import { patchPhotoForm, postPhotoForm } from './photoRequests';
import { useRequest } from './useRequest';

function AuthorTreeLink({ author, onAuthorChange }) {
  const [draft, setDraft] = useState(null);
  const { isSaving, error, send } = useRequest();
  const personPath = `/api/authors/${author.id}/person`;

  const openDraft = (kind) => send(async () => {
    const { data } = await axios.get(`${personPath}/new`);
    setDraft({ ...data, kind });
  });

  const closeDraft = () => setDraft(null);

  const saveAuthor = (savedAuthor) => {
    closeDraft();
    onAuthorChange(savedAuthor);
  };

  const addPerson = (event) => {
    event.preventDefault();
    const person = Object.fromEntries(new FormData(event.currentTarget));
    send(async () => {
      const added = await postPhotoForm(personPath, { person });
      saveAuthor(added);
      if (!added.avatar_url) {
        postPhotoForm(`/api/people/${added.person.id}/${added.network}_avatar`, { url: added.profile_url }).catch(() => {});
      }
    });
  };

  const linkPerson = ({ id }) => send(async () => {
    saveAuthor(await patchPhotoForm(personPath, { person: { id } }));
  });

  return (
    <>
      {author.profile_url && author.person && (
        <div>
          <a className="photo-panel-link" href={personPagePath(author.person.id)} target="_blank">
            In the tree: {author.person.name}
          </a>
        </div>
      )}
      {author.profile_url && !author.person && !draft && (
        <div className="photo-comment-actions">
          <button type="button" className="photo-panel-link" disabled={isSaving} onClick={() => openDraft('add')}>
            Add to tree
          </button>
          <button type="button" className="photo-panel-link" disabled={isSaving} onClick={() => openDraft('link')}>
            Already in the tree
          </button>
        </div>
      )}
      {draft?.kind === 'add' && (
        <form className="person-action-form" onSubmit={addPerson}>
          <div className="person-action-fields">
            <label>First name<input name="first_name" defaultValue={draft.first_name} required autoFocus /></label>
            <label>Last name<input name="last_name" defaultValue={draft.last_name} /></label>
            <label>
              Gender
              <select name="gender" defaultValue={draft.gender || ''} required>
                <option value="" disabled>Choose…</option>
                <option value="male">Male</option>
                <option value="female">Female</option>
                <option value="unknown">Not sure</option>
              </select>
            </label>
          </div>
          <div className="person-photo-actions">
            <button type="submit" className="import-modal-primary" disabled={isSaving}>
              {isSaving ? 'Adding…' : 'Add to tree'}
            </button>
            <button type="button" className="import-modal-secondary" onClick={closeDraft}>Cancel</button>
          </div>
        </form>
      )}
      {draft?.kind === 'link' && (
        <form onSubmit={(event) => event.preventDefault()}>
          <PersonSearch
            label="Who is this in the tree?"
            initialQuery={draft.query}
            isSaving={isSaving}
            onSelect={linkPerson}
          />
          <button type="button" className="photo-panel-link" onClick={closeDraft}>Cancel</button>
        </form>
      )}
      {error && <p className="import-modal-error" role="alert">{error}</p>}
    </>
  );
}

AuthorTreeLink.propTypes = {
  author: PropTypes.shape({
    id: PropTypes.number.isRequired,
    profile_url: PropTypes.string,
    person: PropTypes.shape({ id: PropTypes.string.isRequired, name: PropTypes.string.isRequired }),
  }).isRequired,
  onAuthorChange: PropTypes.func.isRequired,
};

export default AuthorTreeLink;
