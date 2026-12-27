import { useEffect, useId, useState } from 'react';
import Documents from './Documents';
import { countDocuments, filterLibrary } from './documentLibrary';
import { documentFilters } from './documentOwners';
import { documentGroupFrom } from './familyTreeSelection';
import Icon from './Icon';
import TabList from './TabList';
import { panelElementId, tabElementId } from './tabs';
import { useDocuments } from './useDocuments';
import './PersonPage.css';

function DocumentsPage() {
  const id = useId();
  const [selected, setSelected] = useState(documentFilters[0].id);
  const [openGroupId, setOpenGroupId] = useState(() => documentGroupFrom(window.location.search));
  const { library, error, reload } = useDocuments();
  const found = (filterId) => library && filterLibrary(library, filterId);
  const count = (filterId) => (library ? countDocuments(found(filterId)) : undefined);

  const selectFilter = (filterId) => {
    setSelected(filterId);
    setOpenGroupId(null);
  };

  useEffect(() => {
    document.title = 'Documents';
  }, []);

  return (
    <div className="person-page">
      <nav className="person-page-bar">
        <a href="/"><Icon name="back" />Family tree</a>
      </nav>
      <main className="documents-page">
        <section className="person-page-card">
          <h1>Documents</h1>
          <TabList
            id={id}
            label="Whose documents"
            tabs={documentFilters.map((filter) => ({ ...filter, count: count(filter.id) }))}
            selected={selected}
            onSelect={selectFilter}
          />
          <div id={panelElementId(id, selected)} role="tabpanel" aria-labelledby={tabElementId(id, selected)}>
            <Documents
              library={found(selected)}
              error={error}
              openGroupId={openGroupId}
              emptyText={documentFilters.find((filter) => filter.id === selected).empty}
              onChanged={reload}
            />
          </div>
        </section>
      </main>
    </div>
  );
}

export default DocumentsPage;
