import { useState } from 'react';
import PropTypes from 'prop-types';
import MediaCard from './MediaCard';

const players = { video: 'video', audio: 'audio' };

function MediaItemCard({ item, path, onEdit, onDeleted }) {
  const [canPlay, setCanPlay] = useState(true);
  const Player = players[item.kind];

  return (
    <MediaCard
      item={item}
      heading={Player ? item.name : item.title}
      text={item.body}
      path={path}
      onEdit={onEdit}
      onDeleted={onDeleted}
    >
      {Player && canPlay && (
        <Player src={item.file_url} controls preload="metadata" aria-label={item.name} onError={() => setCanPlay(false)} />
      )}
      {Player && !canPlay && (
        <p className="media-card-unplayable" role="alert">This browser cannot play the file. Download it to open in another app.</p>
      )}
    </MediaCard>
  );
}

MediaItemCard.propTypes = {
  item: PropTypes.shape({
    kind: PropTypes.string.isRequired,
    name: PropTypes.string.isRequired,
    title: PropTypes.string,
    body: PropTypes.string,
    file_url: PropTypes.string,
  }).isRequired,
  path: PropTypes.string.isRequired,
  onEdit: PropTypes.func.isRequired,
  onDeleted: PropTypes.func.isRequired,
};

export default MediaItemCard;
