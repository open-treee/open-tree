import { useId, useMemo, useState } from 'react';
import PropTypes from 'prop-types';
import { filterFamilyTrees } from './familyTreeSelection';
import { PersonAvatars } from './PersonAvatar';
import { useRemoteSearch } from './useRemoteSearch';

const optionAvatarSize = 28;
const selectedAvatarSize = 22;

function FamilyTreeSelect({
  families,
  value,
  onChange,
  placeholder = 'Select a family',
  disabled = false,
  className = '',
  search = null,
}) {
  const listboxId = useId();
  const [isOpen, setIsOpen] = useState(false);
  const [query, setQuery] = useState('');
  const [activeIndex, setActiveIndex] = useState(0);
  const selectedFamily = families.find((family) => family.id === value);
  const { results: foundFamilies, isSearching } = useRemoteSearch(isOpen ? query : '', search);
  const filteredFamilies = useMemo(
    () => (search && query.trim() ? foundFamilies : filterFamilyTrees(families, query)),
    [families, foundFamilies, query, search],
  );

  const close = () => {
    setIsOpen(false);
    setQuery('');
    setActiveIndex(0);
  };

  const open = () => {
    if (disabled) {
      return;
    }
    setIsOpen(true);
    setQuery('');
    setActiveIndex(0);
  };

  const select = (family) => {
    if (family.disabled) {
      return;
    }
    onChange(family.id);
    close();
  };

  const handleKeyDown = (event) => {
    if (event.key === 'Escape') {
      close();
      return;
    }

    if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      event.preventDefault();
      if (!isOpen) {
        setIsOpen(true);
        setActiveIndex(0);
        return;
      }

      const direction = event.key === 'ArrowDown' ? 1 : -1;
      setActiveIndex((index) => Math.max(0, Math.min(filteredFamilies.length - 1, index + direction)));
      return;
    }

    if (event.key === 'Enter' && isOpen && filteredFamilies[activeIndex]) {
      event.preventDefault();
      select(filteredFamilies[activeIndex]);
    }
  };

  const handleBlur = (event) => {
    if (!event.currentTarget.contains(event.relatedTarget)) {
      close();
    }
  };

  return (
    <div
      className={`family-tree-select${selectedFamily && !isOpen ? ' has-avatars' : ''} ${className}`.trim()}
      onBlur={handleBlur}
    >
      {selectedFamily && !isOpen && (
        <span className="family-tree-select-selected-avatars" aria-hidden="true">
          <PersonAvatars people={selectedFamily.people} size={selectedAvatarSize} />
        </span>
      )}
      <input
        type="text"
        role="combobox"
        aria-autocomplete="list"
        aria-controls={listboxId}
        aria-expanded={isOpen}
        aria-activedescendant={isOpen && filteredFamilies[activeIndex]
          ? `${listboxId}-option-${activeIndex}`
          : undefined}
        data-family-tree-search
        className="family-tree-select-input"
        value={isOpen ? query : selectedFamily?.name || ''}
        placeholder={placeholder}
        disabled={disabled}
        onFocus={open}
        onClick={open}
        onChange={(event) => {
          setQuery(event.target.value);
          setIsOpen(true);
          setActiveIndex(0);
        }}
        onKeyDown={handleKeyDown}
      />
      <span className="family-tree-select-arrow" aria-hidden="true">⌄</span>
      {isOpen && (
        <div
          id={listboxId}
          className="family-tree-select-options"
          role="listbox"
          onMouseDown={(event) => event.preventDefault()}
        >
          {filteredFamilies.length ? filteredFamilies.map((family, index) => (
            <button
              type="button"
              id={`${listboxId}-option-${index}`}
              role="option"
              aria-selected={family.id === value}
              aria-disabled={family.disabled || undefined}
              disabled={family.disabled}
              data-family-tree-option
              className={`family-tree-select-option${index === activeIndex ? ' is-active' : ''}`}
              key={family.id}
              onMouseEnter={() => setActiveIndex(index)}
              onClick={() => select(family)}
            >
              <PersonAvatars people={family.people} size={optionAvatarSize} />
              <span>{family.name}</span>
            </button>
          )) : (
            <p className="family-tree-select-empty">{isSearching ? 'Searching...' : 'No matching families'}</p>
          )}
        </div>
      )}
    </div>
  );
}

FamilyTreeSelect.propTypes = {
  families: PropTypes.arrayOf(PropTypes.shape({
    id: PropTypes.string.isRequired,
    name: PropTypes.string.isRequired,
    disabled: PropTypes.bool,
    people: PropTypes.arrayOf(PropTypes.shape({
      name: PropTypes.string,
      avatar_url: PropTypes.string,
    })),
  })).isRequired,
  value: PropTypes.string.isRequired,
  onChange: PropTypes.func.isRequired,
  placeholder: PropTypes.string,
  disabled: PropTypes.bool,
  className: PropTypes.string,
  search: PropTypes.func,
};

export default FamilyTreeSelect;
