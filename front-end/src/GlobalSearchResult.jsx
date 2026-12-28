import PropTypes from 'prop-types';
import { fileTypeLabel, isPhoto } from './documentFile';
import Icon from './Icon';
import { PersonAvatars } from './PersonAvatar';
import { lifeYears } from './relativeActions';

const avatarSize = 36;

const documentPicture = (document) => {
  if (document.kind === 'group') return <Icon name="folder" />;
  return isPhoto(document) ? <img src={document.file_url} alt="" /> : fileTypeLabel(document);
};

function GlobalSearchResult({ item: { people, document, details } }) {
  return (
    <>
      <span className="global-search-picture" aria-hidden="true">
        {people
          ? <PersonAvatars people={people} size={avatarSize} />
          : <span className="global-search-file">{documentPicture(document)}</span>}
      </span>
      <span className="global-search-text">
        {(people || [document]).map((each, index) => (
          <span className="global-search-name" key={`${each.name}-${index}`}>
            <strong>{each.name}</strong>
            {each.maiden_name && <span>({each.maiden_name})</span>}
            {people && <small>{lifeYears(each)}</small>}
          </span>
        ))}
        {details && <small className="global-search-details">{details}</small>}
      </span>
    </>
  );
}

GlobalSearchResult.propTypes = {
  item: PropTypes.shape({
    people: PropTypes.arrayOf(PropTypes.shape({ name: PropTypes.string, maiden_name: PropTypes.string })),
    document: PropTypes.shape({ kind: PropTypes.string.isRequired, name: PropTypes.string.isRequired, file_url: PropTypes.string }),
    details: PropTypes.string,
  }).isRequired,
};

export default GlobalSearchResult;
