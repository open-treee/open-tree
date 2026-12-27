import PropTypes from 'prop-types';
import DocumentPreview from './DocumentPreview';
import { opensInBrowser } from './documentFile';
import { ownerPath } from './documentOwners';
import MediaCard from './MediaCard';
import { PersonAvatars } from './PersonAvatar';
import { documentsPath } from './useDocuments';

const avatarSize = 24;

function DocumentCard({ item, showsOwner, onEdit, onDeleted }) {
  const { owner } = item;

  return (
    <MediaCard
      item={item}
      heading={item.name}
      text={item.description}
      path={documentsPath}
      links={opensInBrowser(item) && (
        <a className="photo-panel-link" href={item.file_url} target="_blank" rel="noreferrer">Open</a>
      )}
      onEdit={onEdit}
      onDeleted={onDeleted}
    >
      <DocumentPreview item={item} />
      {showsOwner && owner && (
        <a className="document-card-owner" href={ownerPath(owner)}>
          <PersonAvatars people={owner.people} size={avatarSize} />
          <span>{owner.name}</span>
        </a>
      )}
      {showsOwner && !owner && <p className="document-card-owner">Not linked to a person or a family</p>}
    </MediaCard>
  );
}

DocumentCard.propTypes = {
  item: PropTypes.shape({
    name: PropTypes.string.isRequired,
    description: PropTypes.string,
    file_url: PropTypes.string.isRequired,
    owner: PropTypes.shape({
      kind: PropTypes.string.isRequired,
      id: PropTypes.string.isRequired,
      name: PropTypes.string.isRequired,
      people: PropTypes.arrayOf(PropTypes.object).isRequired,
    }),
  }).isRequired,
  showsOwner: PropTypes.bool.isRequired,
  onEdit: PropTypes.func.isRequired,
  onDeleted: PropTypes.func.isRequired,
};

export default DocumentCard;
