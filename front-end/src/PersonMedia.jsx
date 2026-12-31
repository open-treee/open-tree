import { useEffect, useId, useState } from 'react';
import PropTypes from 'prop-types';
import axios from './axiosConfig';
import { countDocuments } from './documentLibrary';
import { ownerFields, personKind, personOwner } from './documentOwners';
import Documents from './Documents';
import MediaItems from './MediaItems';
import PersonPhotos from './PersonPhotos';
import TabList from './TabList';
import { mediaKinds, withSavedItem } from './mediaKinds';
import { panelElementId, tabElementId } from './tabs';
import { useDocuments } from './useDocuments';
import './PersonMedia.css';

const photoTab = 'photo';
const documentsTab = 'documents';

function PersonMedia({ person, onAvatarChange }) {
  const id = useId();
  const [selected, setSelected] = useState(photoTab);
  const [photoCount, setPhotoCount] = useState();
  const [items, setItems] = useState(null);
  const [error, setError] = useState('');
  const { library, error: documentsError, reload } = useDocuments(ownerFields[personKind], person.id);
  const personPath = `/api/people/${person.id}`;
  const path = `${personPath}/media_items`;

  useEffect(() => {
    const controller = new AbortController();
    axios.get(path, { signal: controller.signal })
      .then(({ data }) => setItems(data))
      .catch(() => {
        if (!controller.signal.aborted) setError('Could not load the media. Refresh the page.');
      });
    return () => controller.abort();
  }, [path]);

  const itemsOf = (kind) => items?.filter((item) => item.kind === kind);
  const tabs = [
    { id: photoTab, label: 'Photo', count: photoCount },
    ...mediaKinds.map(({ kind, label }) => ({ id: kind, label, count: itemsOf(kind)?.length })),
    { id: documentsTab, label: 'Documents', count: library ? countDocuments(library) : undefined },
  ];
  const panelProps = (tabId) => ({
    id: panelElementId(id, tabId),
    role: 'tabpanel',
    'aria-labelledby': tabElementId(id, tabId),
    hidden: tabId !== selected,
  });

  return (
    <section className="person-page-card person-media" id="media">
      <h2>Media</h2>
      <TabList id={id} label="Kind of media" tabs={tabs} selected={selected} onSelect={setSelected} />
      <div {...panelProps(photoTab)}>
        <PersonPhotos
          basePath={personPath}
          avatarUrl={person.avatar_url}
          startExpanded
          onCountChange={setPhotoCount}
          onAvatarChange={onAvatarChange}
        />
      </div>
      {mediaKinds.map((mediaKind) => (
        <div key={mediaKind.kind} {...panelProps(mediaKind.kind)}>
          {error && <p className="import-modal-error" role="alert">{error}</p>}
          {!error && !items && <p className="person-action-note" role="status">Loading…</p>}
          {items && mediaKind.kind === selected && (
            <MediaItems
              mediaKind={mediaKind}
              items={itemsOf(mediaKind.kind)}
              path={path}
              onSaved={(saved) => setItems((current) => withSavedItem(current, saved))}
              onDeleted={(deletedId) => setItems((current) => current.filter((item) => item.id !== deletedId))}
            />
          )}
        </div>
      ))}
      <div {...panelProps(documentsTab)}>
        <Documents
          library={library}
          error={documentsError}
          owner={personOwner(person)}
          emptyText="No documents yet. Keep certificates, letters, scans or tables here."
          onChanged={reload}
        />
      </div>
    </section>
  );
}

PersonMedia.propTypes = {
  person: PropTypes.shape({
    id: PropTypes.string.isRequired,
    name: PropTypes.string.isRequired,
    avatar_url: PropTypes.string,
  }).isRequired,
  onAvatarChange: PropTypes.func.isRequired,
};

export default PersonMedia;
