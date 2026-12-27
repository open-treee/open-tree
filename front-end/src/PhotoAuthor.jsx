import PropTypes from 'prop-types';
import AuthorTreeLink from './AuthorTreeLink';
import { personPagePath } from './familyTreeSelection';
import PersonAvatar from './PersonAvatar';
import { networkNames } from './socialNetworks';

function PhotoAuthor({ author, onAuthorChange, badge, action, children }) {
  const profile = {
    href: author.profile_url || (author.person && personPagePath(author.person.id)) || undefined,
    target: '_blank',
    rel: 'noreferrer',
    title: author.profile_url ? `Open the ${networkNames[author.network]} profile` : undefined,
  };

  return (
    <li>
      <a {...profile} className="photo-comment-profile" tabIndex={-1} aria-hidden="true">
        <PersonAvatar url={author.avatar_url} name={author.name} />
      </a>
      <div>
        <strong><a {...profile}>{author.name}</a></strong>{badge}
        {children}
        <AuthorTreeLink author={author} onAuthorChange={onAuthorChange} />
      </div>
      {action}
    </li>
  );
}

PhotoAuthor.propTypes = {
  author: PropTypes.shape({
    id: PropTypes.number.isRequired,
    name: PropTypes.string.isRequired,
    avatar_url: PropTypes.string,
    network: PropTypes.oneOf(Object.keys(networkNames)),
    profile_url: PropTypes.string,
    person: PropTypes.shape({ id: PropTypes.string.isRequired, name: PropTypes.string.isRequired }),
  }).isRequired,
  onAuthorChange: PropTypes.func.isRequired,
  badge: PropTypes.node,
  action: PropTypes.node,
  children: PropTypes.node,
};

export default PhotoAuthor;
