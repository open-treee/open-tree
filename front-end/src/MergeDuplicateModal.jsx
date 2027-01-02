import PropTypes from 'prop-types';
import FormDialog from './FormDialog';
import PersonAvatar from './PersonAvatar';
import { genderNames } from './factFields';
import { mergeConflicts, mergeSides } from './personMerge';
import { mergeDuplicate } from './personRequests';
import { formatPersonDate, lifeYears } from './relativeActions';
import './MergeDuplicateModal.css';

const [keptSide] = mergeSides;
const avatarSize = 48;

const valueDisplay = {
  avatar: (url) => <PersonAvatar url={url} name="" size={avatarSize} />,
  date: formatPersonDate,
  gender: (value) => genderNames[value],
  relative: (relative) => [relative.name, lifeYears(relative)].filter(Boolean).join(' · '),
};

function MergeDuplicateModal({ person, duplicate, onMerged, onClose }) {
  const conflicts = mergeConflicts(person, duplicate);
  const owners = ['On this page', 'Duplicate'];

  const merge = async (form) => {
    await mergeDuplicate(person.id, duplicate.id, Object.fromEntries(form));
    await onMerged();
  };

  return (
    <FormDialog title="Merge duplicates" className="merge-modal" submitLabel="Merge" onSubmit={merge} onClose={onClose}>
      {(isSaving) => (
        <>
          <ul className="merge-people">
            {[person, duplicate].map((each, index) => (
              <li key={each.id}>
                <PersonAvatar url={each.avatar_url} name={each.name} size={avatarSize} />
                <span>
                  <small>{owners[index]}</small>
                  <strong>{each.name}</strong>
                  <small>{lifeYears(each)}</small>
                </span>
              </li>
            ))}
          </ul>
          {conflicts.length > 0 && <p className="merge-note">The two records differ here. Choose what to keep.</p>}
          {conflicts.map(({ field, label, kind, values }) => (
            <fieldset key={field} className="merge-choice" disabled={isSaving}>
              <legend>{label}</legend>
              {mergeSides.map((side, index) => (
                <label key={side}>
                  <input
                    type="radio"
                    name={field}
                    value={side}
                    defaultChecked={side === keptSide}
                    aria-label={kind === 'avatar' ? owners[index] : undefined}
                  />
                  <span>{valueDisplay[kind]?.(values[index]) ?? values[index]}</span>
                </label>
              ))}
            </fieldset>
          ))}
          <p className="merge-note">
            Relatives, photos, documents, links and all other facts of both records will be together on this page.
            The duplicate will be removed. This cannot be undone.
          </p>
        </>
      )}
    </FormDialog>
  );
}

const personShape = PropTypes.shape({
  id: PropTypes.string.isRequired,
  name: PropTypes.string.isRequired,
  avatar_url: PropTypes.string,
  relatives: PropTypes.shape({ father: PropTypes.object, mother: PropTypes.object }).isRequired,
});

MergeDuplicateModal.propTypes = {
  person: personShape.isRequired,
  duplicate: personShape.isRequired,
  onMerged: PropTypes.func.isRequired,
  onClose: PropTypes.func.isRequired,
};

export default MergeDuplicateModal;
