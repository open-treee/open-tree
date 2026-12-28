import { useState } from 'react';
import PropTypes from 'prop-types';
import PersonDateField from './PersonDateField';
import PersonSearch from './PersonSearch';
import {
  addGodparent,
  godparentFromName,
  godparentFromPerson,
  lessLabel,
  moreLabel,
  visibleBaptismFields,
} from './baptism';

function BaptismFields({ value, onChange, excludePersonId, isSaving = false, hideToggle = false }) {
  const [expanded, setExpanded] = useState(hideToggle);
  const [adding, setAdding] = useState(false);
  const fields = visibleBaptismFields(hideToggle || expanded);
  const takenIds = [excludePersonId, ...value.godparents.map(({ id }) => id)].filter(Boolean);

  const change = (patch) => onChange({ ...value, ...patch });

  const choosePerson = (person) => {
    change({ godparents: addGodparent(value.godparents, godparentFromPerson(person)) });
    setAdding(false);
  };

  const chooseName = (name) => {
    change({ godparents: addGodparent(value.godparents, godparentFromName(name)) });
    setAdding(false);
  };

  return (
    <div className="baptism-fields person-action-wide">
      {!hideToggle && (
        <button
          type="button"
          className="baptism-more"
          aria-expanded={expanded}
          onClick={() => setExpanded((open) => !open)}
        >
          {expanded ? lessLabel : moreLabel}
        </button>
      )}
      {fields.length > 0 && (
        <fieldset className="baptism-details">
          <legend>Baptism</legend>
          <div className="person-action-fields">
            <PersonDateField
              label="Baptism date"
              value={value.baptismDate}
              onChange={(baptismDate) => change({ baptismDate })}
            />
            <label>
              Baptism place
              <input
                type="text"
                value={value.baptismPlace}
                onChange={(event) => change({ baptismPlace: event.target.value })}
              />
            </label>
          </div>
          <div className="baptism-godparents">
            <span className="baptism-godparents-label">Godparents</span>
            {value.godparents.length > 0 && (
              <ul className="baptism-godparent-list">
                {value.godparents.map((godparent) => (
                  <li key={godparent.id || `name:${godparent.name}`}>
                    <span>{godparent.name}{godparent.deleted ? ' (deleted)' : ''}</span>
                    <button
                      type="button"
                      className="person-action-cancel"
                      onClick={() => change({
                        godparents: value.godparents.filter((each) => each !== godparent),
                      })}
                    >
                      Remove
                    </button>
                  </li>
                ))}
              </ul>
            )}
            {adding ? (
              <PersonSearch
                label="Find a godparent"
                isSaving={isSaving}
                takenIds={takenIds}
                takenNote="Already a godparent, or this person"
                onSelect={choosePerson}
                onUseName={chooseName}
              />
            ) : (
              <button type="button" className="photo-panel-link" onClick={() => setAdding(true)}>
                Add godparent
              </button>
            )}
          </div>
        </fieldset>
      )}
    </div>
  );
}

BaptismFields.propTypes = {
  value: PropTypes.shape({
    baptismDate: PropTypes.string.isRequired,
    baptismPlace: PropTypes.string.isRequired,
    godparents: PropTypes.arrayOf(PropTypes.shape({
      id: PropTypes.string,
      name: PropTypes.string.isRequired,
      deleted: PropTypes.bool,
    })).isRequired,
  }).isRequired,
  onChange: PropTypes.func.isRequired,
  excludePersonId: PropTypes.string,
  isSaving: PropTypes.bool,
  hideToggle: PropTypes.bool,
};

export default BaptismFields;
