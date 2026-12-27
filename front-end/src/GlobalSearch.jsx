import { useCallback, useEffect, useId, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import { personName } from './avatarInitials';
import { familyTreePath } from './familyTreeSelection';
import Icon from './Icon';
import { PersonAvatars } from './PersonAvatar';
import { lifeYears } from './relativeActions';
import TabList from './TabList';
import { panelElementId, tabElementId } from './tabs';
import { searchFamilies, searchPeople, useRemoteSearch } from './useRemoteSearch';
import './GlobalSearch.css';

const shortcutCode = 'KeyP';
const openModalSelector = 'dialog[open], [aria-modal="true"]';
const avatarSize = 36;
const firstIndex = 0;
const steps = { ArrowDown: 1, ArrowUp: -1 };

const tabs = [
  { id: 'families', label: 'Families', limit: 50, empty: 'No families match this name.' },
  { id: 'people', label: 'People', limit: 10, empty: 'No people match this name.' },
];

const namesOf = (people) => people.filter(Boolean).map(({ name }) => name).join(', ');

const personDetails = ({ city, relatives: { father, mother, spouses } }) => {
  const parents = namesOf([father, mother]);
  const partners = namesOf(spouses);
  return [partners && `Married to ${partners}`, parents && `Parents: ${parents}`, city].filter(Boolean).join(' · ');
};

const familyItem = ({ id, people }) => ({ id, href: familyTreePath(id), people });

const personItem = (person, personPath) => ({
  id: person.id,
  href: personPath(person.id),
  people: [{ ...person, name: personName(person) || 'Unknown' }],
  details: personDetails(person),
});

function SearchDialog({ personPath, onOpenFamily, onOpenPerson, onClose }) {
  const dialogRef = useRef(null);
  const inputRef = useRef(null);
  const activeLinkRef = useRef(null);
  const id = useId();
  const [query, setQuery] = useState('');
  const [tabId, setTabId] = useState(tabs[firstIndex].id);
  const [selectedIndex, setSelectedIndex] = useState(firstIndex);
  const families = useRemoteSearch(query, searchFamilies);
  const people = useRemoteSearch(query, searchPeople);

  const searches = {
    families: { ...families, items: families.results.map(familyItem), open: onOpenFamily },
    people: { ...people, items: people.results.map((person) => personItem(person, personPath)), open: onOpenPerson },
  };
  const tab = tabs.find((each) => each.id === tabId);
  const { items, open, isSearching, hasError } = searches[tabId];
  const hasQuery = Boolean(query.trim());
  const hasItems = hasQuery && items.length > 0;
  const lastIndex = items.length - 1;
  const activeIndex = Math.min(selectedIndex, lastIndex);
  const optionId = (index) => `${id}-option-${index}`;

  useEffect(() => {
    const dialog = dialogRef.current;
    dialog.showModal();
    inputRef.current.focus();
    return () => dialog.close();
  }, []);

  useEffect(() => {
    activeLinkRef.current?.scrollIntoView({ block: 'nearest' });
  }, [activeIndex, tabId]);

  const selectTab = (nextId) => {
    setTabId(nextId);
    setSelectedIndex(firstIndex);
  };

  const openItem = (event, item) => {
    if (event.metaKey || event.ctrlKey || event.shiftKey) return;
    onClose();
    if (open) {
      event.preventDefault();
      open(item.id);
    }
  };

  const handleListKeys = (event) => {
    if (event.nativeEvent.isComposing) return;
    if (steps[event.key]) {
      event.preventDefault();
      setSelectedIndex(Math.max(firstIndex, Math.min(lastIndex, activeIndex + steps[event.key])));
    }
    if (event.key === 'Enter') {
      event.preventDefault();
      if (hasItems && !isSearching) activeLinkRef.current.click();
    }
  };

  const countLabel = ({ items: found, isSearching: isLoading, hasError: hasFailed }, limit) => {
    if (!hasQuery || isLoading || hasFailed) return undefined;
    return found.length >= limit ? `${limit}+` : found.length;
  };

  const message = () => {
    if (!hasQuery) return 'Type a first, last or maiden name.';
    if (hasError) return 'Could not search. Try again.';
    if (hasItems) return '';
    return isSearching ? 'Searching…' : tab.empty;
  };

  return (
    <dialog
      ref={dialogRef}
      className="global-search"
      aria-label="Search the family tree"
      onCancel={(event) => {
        event.preventDefault();
        onClose();
      }}
      onClick={(event) => {
        if (event.target === dialogRef.current) onClose();
      }}
    >
      <div className="global-search-body">
        <div className="global-search-field">
          <Icon name="search" />
          <input
            ref={inputRef}
            type="text"
            role="combobox"
            aria-label="Name"
            aria-autocomplete="list"
            aria-expanded={hasItems}
            aria-controls={`${id}-results`}
            aria-activedescendant={hasItems ? optionId(activeIndex) : undefined}
            autoComplete="off"
            spellCheck="false"
            placeholder="Search by first, last or maiden name"
            value={query}
            onChange={(event) => {
              setQuery(event.target.value);
              setSelectedIndex(firstIndex);
            }}
            onKeyDown={handleListKeys}
          />
          <button type="button" className="global-search-close" onClick={onClose} aria-label="Close search">Esc</button>
        </div>
        <TabList
          id={id}
          label="What to search"
          tabs={tabs.map(({ id: eachId, label, limit }) => ({ id: eachId, label, count: countLabel(searches[eachId], limit) }))}
          selected={tabId}
          onSelect={selectTab}
          onTabClick={() => inputRef.current.focus()}
        />
        <div className="global-search-panel" id={panelElementId(id, tabId)} role="tabpanel" aria-labelledby={tabElementId(id, tabId)}>
          <p className="global-search-message" role="status">{message()}</p>
          <div
            className="global-search-results"
            id={`${id}-results`}
            role="listbox"
            aria-label={tab.label}
            data-tab={tabId}
            data-stale={isSearching}
            hidden={!hasItems}
          >
            {hasItems && items.map((item, index) => (
              <a
                key={item.id}
                ref={index === activeIndex ? activeLinkRef : undefined}
                id={optionId(index)}
                role="option"
                aria-selected={index === activeIndex}
                tabIndex={-1}
                href={item.href}
                onMouseMove={() => setSelectedIndex(index)}
                onClick={(event) => openItem(event, item)}
              >
                <span className="global-search-avatars" aria-hidden="true">
                  <PersonAvatars people={item.people} size={avatarSize} />
                </span>
                <span className="global-search-text">
                  {item.people.map((person, personIndex) => (
                    <span className="global-search-name" key={`${person.name}-${personIndex}`}>
                      <strong>{person.name}</strong>
                      {person.maiden_name && <span>({person.maiden_name})</span>}
                      <small>{lifeYears(person)}</small>
                    </span>
                  ))}
                  {item.details && <small className="global-search-details">{item.details}</small>}
                </span>
              </a>
            ))}
          </div>
        </div>
        <footer className="global-search-footer">
          <span><kbd>↑</kbd><kbd>↓</kbd> Select</span>
          <span><kbd>↵</kbd> Open</span>
          {hasItems && items.length >= tab.limit && <span>First {tab.limit} shown. Type more to narrow the list.</span>}
        </footer>
      </div>
    </dialog>
  );
}

const searchPropTypes = {
  personPath: PropTypes.func.isRequired,
  onOpenFamily: PropTypes.func,
  onOpenPerson: PropTypes.func,
};

SearchDialog.propTypes = { ...searchPropTypes, onClose: PropTypes.func.isRequired };

function GlobalSearch(props) {
  const [isOpen, setIsOpen] = useState(false);
  const close = useCallback(() => setIsOpen(false), []);

  useEffect(() => {
    const handleShortcut = (event) => {
      const hasModifier = (event.metaKey || event.ctrlKey) && !event.shiftKey && !event.altKey;
      if (event.code !== shortcutCode || !hasModifier) return;
      event.preventDefault();
      if (!event.repeat) setIsOpen((wasOpen) => !wasOpen && !document.querySelector(openModalSelector));
    };
    window.addEventListener('keydown', handleShortcut);
    return () => window.removeEventListener('keydown', handleShortcut);
  }, []);

  return isOpen && <SearchDialog {...props} onClose={close} />;
}

GlobalSearch.propTypes = searchPropTypes;

export default GlobalSearch;
