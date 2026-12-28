import { useCallback, useEffect, useId, useRef, useState } from 'react';
import PropTypes from 'prop-types';
import { personName } from './avatarInitials';
import { documentGroupPath, documentPagePath, familyTreePath } from './familyTreeSelection';
import GlobalSearchResult from './GlobalSearchResult';
import Icon from './Icon';
import { limitNote, overviewId, resultCount, searchSections, shownKinds } from './searchSections';
import TabList from './TabList';
import { panelElementId, tabElementId } from './tabs';
import { searchDocuments, searchFamilies, searchPeople, useRemoteSearch } from './useRemoteSearch';
import './GlobalSearch.css';

const shortcutCode = 'KeyP';
const openModalSelector = 'dialog[open], [aria-modal="true"]';
const firstIndex = 0;
const steps = { ArrowDown: 1, ArrowUp: -1 };

const overview = { id: overviewId, label: 'All', empty: 'No families, people or documents match.' };
const familyKind = { id: 'families', label: 'Families', limit: 50, empty: 'No families match this name.' };
const personKind = { id: 'people', label: 'People', limit: 10, empty: 'No people match this name.' };
const documentKind = { id: 'documents', label: 'Documents', limit: 50, empty: 'No documents have these words in the title or description.' };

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

const documentItem = (document) => ({
  id: document.id,
  href: document.kind === 'group' ? documentGroupPath(document.id) : documentPagePath(document.id),
  document,
  details: [
    document.kind === 'group' && 'Group of documents',
    document.group && `In “${document.group.title}”`,
    document.owner?.name,
    document.description,
  ].filter(Boolean).join(' · '),
});

function SearchDialog({ personPath, onOpenFamily, onOpenPerson, onClose }) {
  const dialogRef = useRef(null);
  const inputRef = useRef(null);
  const activeLinkRef = useRef(null);
  const id = useId();
  const [query, setQuery] = useState('');
  const [tabId, setTabId] = useState(overviewId);
  const [selectedIndex, setSelectedIndex] = useState(firstIndex);
  const families = useRemoteSearch(query, searchFamilies);
  const people = useRemoteSearch(query, searchPeople);
  const documents = useRemoteSearch(query, searchDocuments);

  const kinds = [
    { ...familyKind, ...families, items: families.results.map(familyItem), open: onOpenFamily },
    { ...personKind, ...people, items: people.results.map((person) => personItem(person, personPath)), open: onOpenPerson },
    { ...documentKind, ...documents, items: documents.results.map(documentItem) },
  ];
  const tabs = [overview, ...kinds];
  const tab = tabs.find((each) => each.id === tabId);
  const shown = shownKinds(kinds, tabId);
  const sections = searchSections(kinds, tabId);
  const isSearching = shown.some((kind) => kind.isSearching);
  const hasError = shown.some((kind) => kind.hasError);
  const hasQuery = Boolean(query.trim());
  const hasItems = hasQuery && sections.length > 0;
  const lastIndex = sections.reduce((count, { items }) => count + items.length, 0) - 1;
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

  const openItem = (event, item, open) => {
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

  const countLabel = (id) => {
    const counted = shownKinds(kinds, id);
    return hasQuery && !counted.some((kind) => kind.isSearching || kind.hasError) ? resultCount(counted) : undefined;
  };

  const message = () => {
    if (!hasQuery) return 'Type a name, or words from the title or description of a document.';
    if (hasError) return hasItems ? 'Some results could not be loaded. Try again.' : 'Could not search. Try again.';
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
            aria-label="Search"
            aria-autocomplete="list"
            aria-expanded={hasItems}
            aria-controls={`${id}-results`}
            aria-activedescendant={hasItems ? optionId(activeIndex) : undefined}
            autoComplete="off"
            spellCheck="false"
            placeholder="Search families, people and documents"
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
          tabs={tabs.map(({ id: eachId, label }) => ({ id: eachId, label, count: countLabel(eachId) }))}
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
            data-stale={isSearching}
            hidden={!hasItems}
          >
            {hasItems && sections.map(({ id: kindId, label, items, open, firstIndex: offset }) => (
              <div key={kindId} role="group" aria-label={label} data-kind={kindId}>
                {tabId === overviewId && <h3 aria-hidden="true">{label}</h3>}
                {items.map((item, position) => {
                  const index = offset + position;
                  return (
                    <a
                      key={item.id}
                      ref={index === activeIndex ? activeLinkRef : undefined}
                      id={optionId(index)}
                      role="option"
                      aria-selected={index === activeIndex}
                      tabIndex={-1}
                      href={item.href}
                      onMouseMove={() => setSelectedIndex(index)}
                      onClick={(event) => openItem(event, item, open)}
                    >
                      <GlobalSearchResult item={item} />
                    </a>
                  );
                })}
              </div>
            ))}
          </div>
        </div>
        <footer className="global-search-footer">
          <span><kbd>↑</kbd><kbd>↓</kbd> Select</span>
          <span><kbd>↵</kbd> Open</span>
          {hasItems && <span>{limitNote(kinds, tabId)}</span>}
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
