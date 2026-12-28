import { useEffect, useState } from 'react';
import PropTypes from 'prop-types';

const copiedNoticeMs = 2000;

function CopyLinkButton({ path, className }) {
  const [isCopied, setIsCopied] = useState(false);

  useEffect(() => {
    if (!isCopied) return undefined;
    const timer = setTimeout(() => setIsCopied(false), copiedNoticeMs);
    return () => clearTimeout(timer);
  }, [isCopied]);

  const copy = async () => {
    const { href } = new URL(path, window.location.origin);
    try {
      await navigator.clipboard.writeText(href);
      setIsCopied(true);
    } catch {
      window.prompt('Copy the link:', href);
    }
  };

  return (
    <button type="button" className={className} aria-live="polite" onClick={copy}>
      {isCopied ? 'Link copied' : 'Copy link'}
    </button>
  );
}

CopyLinkButton.propTypes = {
  path: PropTypes.string.isRequired,
  className: PropTypes.string.isRequired,
};

export default CopyLinkButton;
