import PropTypes from 'prop-types';
import { initialsOf } from './avatarInitials';

const defaultAvatarSize = 28;
const initialsFontScale = 0.4;

function PersonAvatar({ url = null, name = '', size = defaultAvatarSize, className = '' }) {
  const style = { width: size, height: size, fontSize: Math.round(size * initialsFontScale) };
  const classes = `person-avatar ${className}`.trim();
  if (url) {
    return <img className={classes} src={url} alt={name} style={style} />;
  }
  return (
    <span className={`${classes} person-avatar--placeholder`} style={style} role="img" aria-label={name || 'No photo'}>
      {initialsOf(name)}
    </span>
  );
}

PersonAvatar.propTypes = {
  url: PropTypes.string,
  name: PropTypes.string,
  size: PropTypes.number,
  className: PropTypes.string,
};

export function PersonAvatars({ people, size = defaultAvatarSize }) {
  if (!people?.length) {
    return <PersonAvatar size={size} />;
  }
  return (
    <span className="person-avatars">
      {people.map((person, index) => (
        <PersonAvatar key={`${person.name}-${index}`} url={person.avatar_url} name={person.name} size={size} />
      ))}
    </span>
  );
}

PersonAvatars.propTypes = {
  people: PropTypes.arrayOf(PropTypes.shape({
    name: PropTypes.string,
    avatar_url: PropTypes.string,
  })),
  size: PropTypes.number,
};

export default PersonAvatar;
