import PropTypes from 'prop-types';
import CopyLinkButton from './CopyLinkButton';
import DocumentOwner from './DocumentOwner';
import DocumentPreview from './DocumentPreview';
import { opensInBrowser } from './documentFile';
import { documentPagePath } from './familyTreeSelection';
import MediaCard from './MediaCard';
import { documentsPath } from './useDocuments';

function DocumentCard({ item, showsOwner = false, onEdit, onDeleted }) {
  const pagePath = documentPagePath(item.id);

  return (
    <MediaCard
      item={item}
      heading={<a href={pagePath}>{item.name}</a>}
      text={item.description}
      path={documentsPath}
      links={(
        <>
          {opensInBrowser(item) && (
            <a className="photo-panel-link" href={item.file_url} target="_blank" rel="noreferrer">Open</a>
          )}
          <CopyLinkButton path={pagePath} className="photo-panel-link" />
        </>
      )}
      onEdit={onEdit}
      onDeleted={onDeleted}
    >
      <DocumentPreview item={item} />
      {showsOwner && <DocumentOwner owner={item.owner} />}
    </MediaCard>
  );
}

DocumentCard.propTypes = {
  item: PropTypes.shape({
    id: PropTypes.string.isRequired,
    name: PropTypes.string.isRequired,
    description: PropTypes.string,
    file_url: PropTypes.string.isRequired,
    owner: PropTypes.object,
  }).isRequired,
  showsOwner: PropTypes.bool,
  onEdit: PropTypes.func.isRequired,
  onDeleted: PropTypes.func.isRequired,
};

export default DocumentCard;
