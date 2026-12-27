import { useEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import PropTypes from 'prop-types';
import AvatarCropModal from './AvatarCropModal';
import Icon from './Icon';
import PersonAvatar from './PersonAvatar';
import { useRequest } from './useRequest';

const busySelector = 'dialog[open], [aria-modal="true"]';
const fieldSelector = 'input, textarea, [contenteditable="true"]';
const isImage = ({ type }) => type.startsWith('image/');

function AvatarEditor({ url = null, name, size, onSave }) {
  const inputRef = useRef(null);
  const [file, setFile] = useState(null);
  const { isSaving, error, send } = useRequest();

  useEffect(() => {
    const handlePaste = (event) => {
      const image = [...event.clipboardData.files].find(isImage);
      if (!image || isSaving || event.target.closest(fieldSelector) || document.querySelector(busySelector)) return;
      event.preventDefault();
      setFile(image);
    };
    document.addEventListener('paste', handlePaste);
    return () => document.removeEventListener('paste', handlePaste);
  }, [isSaving]);

  const chooseFile = (event) => {
    const [chosen] = event.target.files;
    event.target.value = '';
    if (chosen) setFile(chosen);
  };

  const save = (cropped) => {
    setFile(null);
    send(() => onSave(cropped));
  };

  return (
    <div className="avatar-editor">
      <button
        type="button"
        title="Choose a file, or paste an image anywhere on the page"
        disabled={isSaving}
        onClick={() => inputRef.current.click()}
      >
        <PersonAvatar url={url} name={name} size={size} />
        <span><Icon name="edit" />{isSaving ? 'Saving…' : url ? 'Change photo' : 'Add photo'}</span>
      </button>
      <input ref={inputRef} type="file" accept="image/*" aria-label={`Photo of ${name}`} hidden onChange={chooseFile} />
      {error && <p className="import-modal-error" role="alert">{error}</p>}
      {file && createPortal(<AvatarCropModal file={file} onCancel={() => setFile(null)} onSave={save} />, document.body)}
    </div>
  );
}

AvatarEditor.propTypes = {
  url: PropTypes.string,
  name: PropTypes.string.isRequired,
  size: PropTypes.number.isRequired,
  onSave: PropTypes.func.isRequired,
};

export default AvatarEditor;
