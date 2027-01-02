import { useState } from 'react';
import PropTypes from 'prop-types';
import AvatarCropModal from './AvatarCropModal';
import FaceMatchesModal from './FaceMatchesModal';
import { personPagePath, personTreePath } from './familyTreeSelection';
import Icon from './Icon';
import PersonAvatar from './PersonAvatar';
import { saveAvatar } from './personRequests';
import PersonSearch from './PersonSearch';
import PhotoAuthor from './PhotoAuthor';
import PhotoBackSide from './PhotoBackSide';
import PhotoCommentForm from './PhotoCommentForm';
import PhotoDescription from './PhotoDescription';
import PhotoLikes from './PhotoLikes';
import PhotoSuggestions from './PhotoSuggestions';
import { centerTarget, frameAround, maxSide, minSide, sideStep } from './photoFrames';
import { deletePhotoResource, patchPhotoForm, postPhotoForm } from './photoRequests';
import { useRequest } from './useRequest';

function PhotoPanel({
  photo, path, canAssign, ratio, target, onTargetChange, highlightedTagId, onHighlight,
  suggestions, onHighlightFace, onFacesChange, onSigned, onChange, onBackChange, onAuthorChange, onAvatarChange, onRemoved,
}) {
  const [isCommenting, setIsCommenting] = useState(false);
  const [isAssigning, setIsAssigning] = useState(false);
  const [editedTagId, setEditedTagId] = useState(null);
  const [searchedTagId, setSearchedTagId] = useState(null);
  const [newTagId, setNewTagId] = useState(null);
  const [avatarTagId, setAvatarTagId] = useState(null);
  const { isSaving, error, send } = useRequest();

  const addTag = (who) => send(async () => {
    const tag = await postPhotoForm(`/api/photos/${photo.id}/tags`, {
      tag: { ...who, ...frameAround(target, ratio) },
    });
    onSigned([tag]);
    setNewTagId(tag.id);
    onTargetChange(null);
  });

  const changeTag = (tag, who) => send(async () => {
    const changed = await patchPhotoForm(`/api/photos/${photo.id}/tags/${tag.id}`, { tag: who });
    onChange((current) => ({ ...current, tags: current.tags.map((each) => (each.id === tag.id ? changed : each)) }));
    setEditedTagId(null);
  });

  const removeTag = (tag) => send(async () => {
    await deletePhotoResource(`/api/photos/${photo.id}/tags/${tag.id}`);
    onHighlight(null);
    onChange((current) => ({ ...current, tags: current.tags.filter(({ id }) => id !== tag.id) }));
  });

  const removeComment = (comment) => {
    if (!window.confirm('Delete this comment?')) return;
    send(async () => {
      await deletePhotoResource(`/api/photos/${photo.id}/comments/${comment.id}`);
      onChange((current) => ({ ...current, comments: current.comments.filter(({ id }) => id !== comment.id) }));
    });
  };

  const removePhoto = () => {
    const ownerNote = photo.owner ? ` It will also disappear from the photos of ${photo.owner.name}.` : '';
    if (!window.confirm(`Delete this photo together with its comments and likes?${ownerNote} This cannot be undone.`)) return;
    send(async () => {
      await deletePhotoResource(`/api/photos/${photo.id}`);
      onRemoved();
    });
  };

  const assignPhoto = (person) => send(async () => {
    await patchPhotoForm(`${path}/${photo.id}`, { photo: { person_id: person.id } });
    onRemoved();
  });

  const saveTagAvatar = async (file) => {
    onAvatarChange(await saveAvatar(avatarTag.person.id, file));
    setAvatarTagId(null);
  };

  const signSuggested = (tags) => {
    onSigned(tags);
    setNewTagId(tags[0].id);
  };

  const newTag = photo.tags.find(({ id }) => id === newTagId);
  const searchedTag = photo.tags.find(({ id }) => id === searchedTagId);
  const avatarTag = photo.tags.find(({ id }) => id === avatarTagId);
  const taggedIds = photo.tags.flatMap(({ person }) => person?.id ?? []);
  const errorMessage = error && <p className="import-modal-error" role="alert">{error}</p>;

  if (target) {
    return (
      <>
        <div className="photo-panel-heading">
          <h3>Who is this?</h3>
          <button type="button" className="photo-panel-link" onClick={() => onTargetChange(null)}>Cancel</button>
        </div>
        <p className="person-action-note">Click another place on the photo to move the frame.</p>
        <label className="photo-panel-range">
          Frame size
          <input
            type="range"
            min={minSide}
            max={maxSide}
            step={sideStep}
            value={target.side}
            onChange={(event) => onTargetChange({ ...target, side: Number(event.target.value) })}
          />
        </label>
        {errorMessage}
        <PersonSearch
          label="Find them in the tree or type their name"
          isSaving={isSaving}
          onSelect={({ id }) => addTag({ person_id: id })}
          onUseName={(name) => addTag({ name })}
          takenIds={taggedIds}
          takenNote="Already on this photo"
        />
      </>
    );
  }

  return (
    <>
      {!editedTagId && errorMessage}
      {photo.owner && (
        <p className="person-action-note">
          From the photos of <a href={personPagePath(photo.owner.id)} target="_blank">{photo.owner.name}</a>
        </p>
      )}
      <PhotoDescription
        path={path && `${path}/${photo.id}`}
        description={photo.description}
        onSaved={({ description }) => onChange((current) => ({ ...current, description }))}
      />
      <PhotoBackSide photo={photo} onChange={onBackChange} />
      <section>
        <div className="photo-panel-heading">
          <h3>People {photo.tags.length > 0 && <span>{photo.tags.length}</span>}</h3>
          <button type="button" className="photo-panel-link" disabled={!ratio} onClick={() => onTargetChange(centerTarget)}>
            Tag a person
          </button>
        </div>
        {newTag && (
          <div className="photo-tag-find">
            <span>{newTag.name} is signed.</span>
            <button type="button" className="import-modal-primary" onClick={() => setSearchedTagId(newTag.id)}>Find on other photos</button>
          </div>
        )}
        {suggestions.length > 0 && (
          <PhotoSuggestions
            imageUrl={photo.image_url}
            suggestions={suggestions}
            onHighlight={onHighlightFace}
            onSigned={signSuggested}
            onRejected={onFacesChange}
          />
        )}
        {photo.tags.length ? (
          <ul className="photo-panel-people">
            {photo.tags.map((tag) => (editedTagId === tag.id ? (
              <li key={tag.id}>
                <form onSubmit={(event) => event.preventDefault()}>
                  {errorMessage}
                  <PersonSearch
                    label="Change the name or find them in the tree"
                    initialQuery={tag.name}
                    isSaving={isSaving}
                    onSelect={({ id }) => changeTag(tag, { person_id: id })}
                    onUseName={(name) => changeTag(tag, { name })}
                    takenIds={taggedIds}
                    takenNote="Already on this photo"
                  />
                  <button type="button" className="photo-panel-link" onClick={() => setEditedTagId(null)}>Cancel</button>
                </form>
              </li>
            ) : (
              <li
                key={tag.id}
                data-highlighted={highlightedTagId === tag.id}
                onPointerEnter={() => onHighlight(tag.id)}
                onPointerLeave={() => onHighlight(null)}
              >
                <a href={tag.person ? personPagePath(tag.person.id) : undefined} target="_blank">
                  <PersonAvatar url={tag.person?.avatar_url} name={tag.name} />
                  <span>{tag.name}</span>
                </a>
                {tag.person && !tag.person.avatar_url && (
                  <button
                    type="button"
                    className="photo-panel-action"
                    aria-label={`Use this photo as the avatar of ${tag.name}`}
                    title="Use this photo as their avatar"
                    aria-haspopup="dialog"
                    onClick={() => setAvatarTagId(tag.id)}
                  >
                    <Icon name="camera" />
                  </button>
                )}
                {tag.person
                  ? <a className="photo-panel-link" href={personTreePath(tag.person.id)} target="_blank">Show in tree</a>
                  : (
                    <button
                      type="button"
                      className="photo-panel-link"
                      aria-label={`Edit ${tag.name}`}
                      onClick={() => setEditedTagId(tag.id)}
                    >
                      Edit
                    </button>
                  )}
                <button
                  type="button"
                  className="photo-panel-action"
                  aria-label={`Find ${tag.name} on other photos`}
                  title="Find on other photos"
                  onClick={() => setSearchedTagId(tag.id)}
                >
                  <Icon name="search" />
                </button>
                <button
                  type="button"
                  className="photo-panel-remove"
                  aria-label={`Remove ${tag.name} from this photo`}
                  disabled={isSaving}
                  onClick={() => removeTag(tag)}
                >
                  <Icon name="close" />
                </button>
              </li>
            )))}
          </ul>
        ) : (
          <p className="person-action-note">Point at a face on the photo and click it to say who it is.</p>
        )}
      </section>
      <PhotoLikes
        photo={photo}
        onCountChange={(count) => onChange((current) => ({ ...current, likes_count: count }))}
        onAuthorChange={onAuthorChange}
      />
      <section>
        <div className="photo-panel-heading">
          <h3>Comments {photo.comments.length > 0 && <span>{photo.comments.length}</span>}</h3>
          {!isCommenting && (
            <button type="button" className="photo-panel-link" onClick={() => setIsCommenting(true)}>Add a comment</button>
          )}
        </div>
        {isCommenting && (
          <PhotoCommentForm
            photoId={photo.id}
            onSaved={(comment) => {
              onChange((current) => ({ ...current, comments: [...current.comments, comment] }));
              setIsCommenting(false);
            }}
            onClose={() => setIsCommenting(false)}
          />
        )}
        {!photo.comments.length && !isCommenting && <p className="person-action-note">No comments yet.</p>}
        <ul className="photo-panel-comments">
          {photo.comments.map((comment) => (
            <PhotoAuthor
              key={comment.id}
              author={comment.author}
              onAuthorChange={onAuthorChange}
              action={(
                <button
                  type="button"
                  className="photo-panel-remove"
                  aria-label={`Delete the comment by ${comment.author.name}`}
                  disabled={isSaving}
                  onClick={() => removeComment(comment)}
                >
                  <Icon name="close" />
                </button>
              )}
            >
              <p>{comment.body}</p>
            </PhotoAuthor>
          ))}
        </ul>
      </section>
      {canAssign && isAssigning && (
        <section>
          <div className="photo-panel-heading">
            <h3>Whose photo is this?</h3>
            <button type="button" className="photo-panel-link" onClick={() => setIsAssigning(false)}>Cancel</button>
          </div>
          <PersonSearch label="Find them in the tree" isSaving={isSaving} onSelect={assignPhoto} />
        </section>
      )}
      {searchedTag && (
        <FaceMatchesModal
          tag={searchedTag}
          imageUrl={photo.image_url}
          onSigned={onSigned}
          onClose={() => {
            setSearchedTagId(null);
            setNewTagId(null);
          }}
        />
      )}
      {avatarTag && (
        <AvatarCropModal
          source={photo.image_url}
          face={avatarTag}
          onCancel={() => setAvatarTagId(null)}
          onSave={saveTagAvatar}
        />
      )}
      <div className="person-photo-actions photo-panel-footer">
        {canAssign && !isAssigning && (
          <button type="button" className="import-modal-primary" onClick={() => setIsAssigning(true)}>Assign to person</button>
        )}
        {photo.download_url && (
          <a className="import-modal-secondary" href={photo.download_url} download={photo.filename}>Download</a>
        )}
        {photo.facebook_url && (
          <a className="import-modal-secondary" href={photo.facebook_url} target="_blank" rel="noreferrer">Facebook source</a>
        )}
        <button type="button" className="person-photo-delete" disabled={isSaving} onClick={removePhoto}>Delete photo</button>
      </div>
    </>
  );
}

PhotoPanel.propTypes = {
  photo: PropTypes.object.isRequired,
  path: PropTypes.string,
  canAssign: PropTypes.bool,
  ratio: PropTypes.number,
  target: PropTypes.shape({ side: PropTypes.number.isRequired }),
  onTargetChange: PropTypes.func.isRequired,
  highlightedTagId: PropTypes.number,
  onHighlight: PropTypes.func.isRequired,
  suggestions: PropTypes.arrayOf(PropTypes.object).isRequired,
  onHighlightFace: PropTypes.func.isRequired,
  onFacesChange: PropTypes.func.isRequired,
  onSigned: PropTypes.func.isRequired,
  onChange: PropTypes.func.isRequired,
  onBackChange: PropTypes.func.isRequired,
  onAuthorChange: PropTypes.func.isRequired,
  onAvatarChange: PropTypes.func.isRequired,
  onRemoved: PropTypes.func.isRequired,
};

export default PhotoPanel;
