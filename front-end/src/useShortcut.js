import { useEffect, useRef } from 'react';
import { dispatchShortcut } from './shortcutDispatch';

const bindings = new Set();
const handleKeyDown = (event) => dispatchShortcut(bindings, event);

export const useShortcut = (shortcut, run, dialogRef) => {
  const runRef = useRef(run);

  useEffect(() => {
    runRef.current = run;
  });

  useEffect(() => {
    const binding = { shortcut, scope: () => dialogRef?.current ?? document, run: () => runRef.current() };
    bindings.add(binding);
    window.addEventListener('keydown', handleKeyDown);
    return () => {
      bindings.delete(binding);
      if (!bindings.size) window.removeEventListener('keydown', handleKeyDown);
    };
  }, [shortcut, dialogRef]);
};
