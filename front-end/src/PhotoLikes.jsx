import { useEffect, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import Icon from './Icon';
import PhotoAuthor from './PhotoAuthor';
import PhotoLikeForm from './PhotoLikeForm';
import { deletePhotoResource } from './photoRequests';
import { networkNames, reactions } from './socialNetworks';
import { useRequest } from './useRequest';

const previewSize = 5;

function PhotoLikes({ photo, onCountChange, onAuthorChange }) {
  const path = `/api/photos/${photo.id}/likes`;
  const [likes, setLikes] = useState([]);
  const [hasFailed, setHasFailed] = useState(false);
  const [showsAll, setShowsAll] = useState(false);
  const [isAdding, setIsAdding] = useState(false);
  const { isSaving, error, send } = useRequest();
  const { likes_count: count, facebook_likes_count: facebookLikes, facebook_shares_count: facebookShares } = photo;
  const hasLikes = count > 0;
  const visible = showsAll ? likes : likes.slice(0, previewSize);
  const hidden = facebookLikes - likes.filter(({ network }) => network === 'facebook').length;

  useEffect(() => {
    if (!hasLikes) return undefined;

    const controller = new AbortController();
    axios.get(path, { signal: controller.signal })
      .then(({ data }) => setLikes(data))
      .catch(() => {
        if (!controller.signal.aborted) setHasFailed(true);
      });
    return () => controller.abort();
  }, [path, hasLikes]);

  const change = (next) => {
    setLikes(next);
    onCountChange(next.length);
  };

  const remove = (like) => {
    if (!window.confirm(`Remove the like by ${like.author.name}?`)) return;
    send(async () => {
      await deletePhotoResource(`${path}/${like.id}`);
      change(likes.filter(({ id }) => id !== like.id));
    });
  };

  const changeAuthor = (author) => {
    setLikes((current) => current.map((like) => (like.author.id === author.id ? { ...like, author } : like)));
    onAuthorChange(author);
  };

  return (
    <section>
      <div className="photo-panel-heading">
        <h3>Likes {hasLikes && <span>{count}</span>}</h3>
        {!isAdding && (
          <button type="button" className="photo-panel-link" onClick={() => setIsAdding(true)}>Add a like</button>
        )}
      </div>
      {facebookShares > 0 && (
        <p className="photo-shares" title="Facebook shows the number of shares, but not who shared the photo.">
          <Icon name="share" />Shared on Facebook: {facebookShares}
        </p>
      )}
      {isAdding && (
        <PhotoLikeForm
          path={path}
          onSaved={(like) => {
            change([...likes, like]);
            setIsAdding(false);
          }}
          onClose={() => setIsAdding(false)}
        />
      )}
      {hasFailed && <p className="import-modal-error" role="alert">Could not load the likes. Open the photo again.</p>}
      {error && <p className="import-modal-error" role="alert">{error}</p>}
      {!hasLikes && !isAdding && <p className="person-action-note">No likes yet.</p>}
      <ul className="photo-panel-comments">
        {visible.map((like) => (
          <PhotoAuthor
            key={like.id}
            author={like.author}
            onAuthorChange={changeAuthor}
            badge={(
              <span className="photo-like-badge">
                <span role="img" aria-label={reactions[like.reaction].label}>{reactions[like.reaction].emoji}</span>
                {networkNames[like.network]}
              </span>
            )}
            action={(
              <button
                type="button"
                className="photo-panel-remove"
                aria-label={`Remove the like by ${like.author.name}`}
                disabled={isSaving}
                onClick={() => remove(like)}
              >
                <Icon name="close" />
              </button>
            )}
          />
        ))}
      </ul>
      {likes.length > visible.length && (
        <button type="button" className="photo-panel-link photo-likes-more" onClick={() => setShowsAll(true)}>
          Show all {likes.length}
        </button>
      )}
      {likes.length > 0 && likes.length === visible.length && hidden > 0 && (
        <p className="person-action-note">Facebook counts {hidden} more, but does not show who they are.</p>
      )}
    </section>
  );
}

PhotoLikes.propTypes = {
  photo: PropTypes.shape({
    id: PropTypes.number.isRequired,
    likes_count: PropTypes.number.isRequired,
    facebook_likes_count: PropTypes.number,
    facebook_shares_count: PropTypes.number,
  }).isRequired,
  onCountChange: PropTypes.func.isRequired,
  onAuthorChange: PropTypes.func.isRequired,
};

export default PhotoLikes;
