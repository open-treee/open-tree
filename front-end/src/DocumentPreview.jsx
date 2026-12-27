import PropTypes from 'prop-types';
import { fileTypeLabel, isPhoto } from './documentFile';

function DocumentPreview({ item }) {
  if (isPhoto(item)) {
    return (
      <a className="media-document-photo" href={item.file_url} target="_blank" rel="noreferrer">
        <img src={item.file_url} alt={item.name} loading="lazy" />
      </a>
    );
  }

  return (
    <p className="media-document-file">
      <span className="media-document-type" aria-hidden="true">{fileTypeLabel(item)}</span>
      <small>{item.filename}<br />{item.file_size}</small>
    </p>
  );
}

DocumentPreview.propTypes = {
  item: PropTypes.shape({
    name: PropTypes.string.isRequired,
    file_url: PropTypes.string.isRequired,
    filename: PropTypes.string.isRequired,
    content_type: PropTypes.string.isRequired,
    file_size: PropTypes.string.isRequired,
  }).isRequired,
};

export default DocumentPreview;
