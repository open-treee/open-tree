import { useEffect, useId, useState } from 'react';
import Documents from './Documents';
import { documentFilters, filterDocuments } from './documentOwners';
import Icon from './Icon';
import TabList from './TabList';
import { panelElementId, tabElementId } from './tabs';
import { useDocuments } from './useDocuments';
import './PersonPage.css';

function DocumentsPage() {
  const id = useId();
  const [selected, setSelected] = useState(documentFilters[0].id);
  const { documents, error, reload } = useDocuments();
  const found = (filterId) => documents && filterDocuments(documents, filterId);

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
            tabs={documentFilters.map((filter) => ({ ...filter, count: found(filter.id)?.length }))}
            selected={selected}
            onSelect={setSelected}
          />
          <div id={panelElementId(id, selected)} role="tabpanel" aria-labelledby={tabElementId(id, selected)}>
            <Documents
              documents={found(selected)}
              error={error}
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
