import { useEffect } from 'react';

/**
 * Closes a popup when a pointer goes down outside `ref`.
 *
 * The listener runs in the capture phase on purpose. react-d3-tree drives the
 * tree canvas with d3-zoom, which stops propagation on mousedown, so a
 * bubble-phase listener never sees clicks that land on the canvas.
 */
export const useDismissOnOutsideClick = (isOpen, ref, onDismiss) => {
  useEffect(() => {
    if (!isOpen) {
      return undefined;
    }

    const handlePointerDown = (event) => {
      if (!ref.current || ref.current.contains(event.target)) {
        return;
      }
      onDismiss();
    };

    const handleKeyDown = (event) => {
      if (event.key === 'Escape') {
        onDismiss();
      }
    };

    document.addEventListener('mousedown', handlePointerDown, true);
    document.addEventListener('touchstart', handlePointerDown, true);
    document.addEventListener('keydown', handleKeyDown);
    return () => {
      document.removeEventListener('mousedown', handlePointerDown, true);
      document.removeEventListener('touchstart', handlePointerDown, true);
      document.removeEventListener('keydown', handleKeyDown);
    };
  }, [isOpen, ref, onDismiss]);
};
