import PropTypes from 'prop-types';
import { ownerPath } from './documentOwners';
import { PersonAvatars } from './PersonAvatar';

const avatarSize = 24;

function DocumentOwner({ owner }) {
  if (!owner) return <p className="document-card-owner">Not linked to a person or a family</p>;

  return (
    <a className="document-card-owner" href={ownerPath(owner)}>
      <PersonAvatars people={owner.people} size={avatarSize} />
      <span>{owner.name}</span>
    </a>
  );
}

DocumentOwner.propTypes = {
  owner: PropTypes.shape({
    kind: PropTypes.string.isRequired,
    id: PropTypes.string.isRequired,
    name: PropTypes.string.isRequired,
    people: PropTypes.arrayOf(PropTypes.object).isRequired,
  }),
};

export default DocumentOwner;
