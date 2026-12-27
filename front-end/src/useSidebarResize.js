import { useCallback, useEffect, useState } from 'react';

const minWidth = 220;
const maxWidth = 420;
const initialWidth = 260;

const clientX = (event) => (event.touches?.length ? event.touches[0].clientX : event.clientX);

// Drag the sidebar's edge with a mouse or a finger; the width stays between minWidth and maxWidth.
export const useSidebarResize = (pageRef, isOpen) => {
  const [width, setWidth] = useState(initialWidth);
  const [isResizing, setIsResizing] = useState(false);

  const resizeTo = useCallback((x) => {
    const pageLeft = pageRef.current?.getBoundingClientRect().left ?? 0;
    setWidth(Math.min(maxWidth, Math.max(minWidth, x - pageLeft)));
  }, [pageRef]);

  const startResize = (event) => {
    if (!isOpen) {
      return;
    }
    event.preventDefault();
    setIsResizing(true);
    resizeTo(clientX(event));
  };

  useEffect(() => {
    if (!isResizing) {
      return undefined;
    }

    const handleMove = (event) => {
      if (event.cancelable) {
        event.preventDefault();
      }
      resizeTo(clientX(event));
    };
    const handleEnd = () => setIsResizing(false);

    document.addEventListener('mousemove', handleMove);
    document.addEventListener('mouseup', handleEnd);
    document.addEventListener('touchmove', handleMove, { passive: false });
    document.addEventListener('touchend', handleEnd);
    document.body.style.userSelect = 'none';
    return () => {
      document.removeEventListener('mousemove', handleMove);
      document.removeEventListener('mouseup', handleEnd);
      document.removeEventListener('touchmove', handleMove);
      document.removeEventListener('touchend', handleEnd);
      document.body.style.userSelect = '';
    };
  }, [isResizing, resizeTo]);

  return { width, isResizing, startResize };
};
