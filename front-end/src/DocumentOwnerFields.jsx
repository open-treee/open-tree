import { useState } from 'react';
import PropTypes from 'prop-types';
import { personName } from './avatarInitials';
import FamilySearch from './FamilySearch';
import { PersonAvatars } from './PersonAvatar';
import PersonSearch from './PersonSearch';
import { familyKind, familyOwner, noOwnerKind, ownerFields, ownerKind, personKind, personOwner } from './documentOwners';

const avatarSize = 36;

const choices = [
  { kind: personKind, label: 'One person' },
  { kind: familyKind, label: 'A family' },
  { kind: noOwnerKind, label: 'No one' },
];

function DocumentOwnerFields({ record = 'document', legend = 'Whose document is this?', initialOwner = null, isSaving, onReadyChange }) {
  const [kind, setKind] = useState(ownerKind(initialOwner));
  const [owner, setOwner] = useState(initialOwner);
  const initialQuery = initialOwner?.people[0]?.name;

  const choose = (nextOwner) => {
    setOwner(nextOwner);
    onReadyChange(Boolean(nextOwner));
  };

  const chooseKind = (nextKind) => {
    const nextOwner = ownerKind(initialOwner) === nextKind ? initialOwner : null;
    setKind(nextKind);
    setOwner(nextOwner);
    onReadyChange(nextKind === noOwnerKind || Boolean(nextOwner));
  };

  return (
    <fieldset className="document-owner" disabled={isSaving}>
      <legend>{legend}</legend>
      <div className="document-owner-kinds">
        {choices.map((choice) => (
          <label key={choice.kind}>
            <input type="radio" name="owner" checked={choice.kind === kind} onChange={() => chooseKind(choice.kind)} />
            {choice.label}
          </label>
        ))}
      </div>
      {Object.entries(ownerFields).map(([fieldKind, field]) => (
        <input key={field} type="hidden" name={`${record}[${field}]`} value={owner?.kind === fieldKind ? owner.id : ''} />
      ))}
      {owner && (
        <div className="document-owner-chosen">
          <PersonAvatars people={owner.people} size={avatarSize} />
          <strong>{owner.name}</strong>
          <button type="button" className="photo-panel-link" onClick={() => choose(null)}>Change</button>
        </div>
      )}
      {!owner && kind === personKind && (
        <PersonSearch
          label="Find the person"
          isSaving={isSaving}
          initialQuery={initialQuery}
          onSelect={(person) => choose(personOwner({ ...person, name: personName(person) }))}
        />
      )}
      {!owner && kind === familyKind && (
        <FamilySearch
          label="Find the family"
          isSaving={isSaving}
          initialQuery={initialQuery}
          onSelect={(family) => choose(familyOwner(family))}
        />
      )}
    </fieldset>
  );
}

DocumentOwnerFields.propTypes = {
  record: PropTypes.string,
  legend: PropTypes.string,
  initialOwner: PropTypes.shape({
    kind: PropTypes.string.isRequired,
    id: PropTypes.string.isRequired,
    name: PropTypes.string.isRequired,
    people: PropTypes.arrayOf(PropTypes.shape({ name: PropTypes.string })).isRequired,
  }),
  isSaving: PropTypes.bool.isRequired,
  onReadyChange: PropTypes.func.isRequired,
};

export default DocumentOwnerFields;
