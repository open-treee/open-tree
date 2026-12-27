import { useEffect, useState } from 'react';
import axios from './axiosConfig';
import App from './App.jsx';
import DocumentPage from './DocumentPage';
import DocumentsPage from './DocumentsPage';
import FaceScanStatus from './FaceScanStatus';
import GlobalSearch from './GlobalSearch';
import PersonPage from './PersonPage';
import { documentPageFrom, isDocumentsPage, personPageFrom, personPagePath } from './familyTreeSelection';
import { useThemePreference } from './useThemePreference';

const UNAUTHORIZED = 401;

const pageAt = (pathname) => {
  const personId = personPageFrom(pathname);
  const documentId = documentPageFrom(pathname);
  if (personId) return <PersonPage personId={personId} />;
  if (documentId) return <DocumentPage documentId={documentId} />;
  return isDocumentsPage(pathname) ? <DocumentsPage /> : null;
};

function LoginGate() {
  useThemePreference();
  const [status, setStatus] = useState('checking');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const [isSigningIn, setIsSigningIn] = useState(false);

  useEffect(() => {
    const interceptor = axios.interceptors.response.use(undefined, (requestError) => {
      if (requestError.response?.status === UNAUTHORIZED) {
        setStatus('signedOut');
      }
      return Promise.reject(requestError);
    });
    axios.get('/api/session')
      .then(() => setStatus('signedIn'))
      .catch(() => setStatus('signedOut'));
    return () => axios.interceptors.response.eject(interceptor);
  }, []);

  const signIn = async (event) => {
    event.preventDefault();
    try {
      setIsSigningIn(true);
      setError('');
      await axios.post('/api/session', { email, password });
      setPassword('');
      setStatus('signedIn');
    } catch (signInError) {
      setError(signInError.response?.data?.error || 'Unable to sign in.');
    } finally {
      setIsSigningIn(false);
    }
  };

  const signOut = async () => {
    await axios.delete('/api/session');
    setStatus('signedOut');
  };

  if (status === 'checking') {
    return null;
  }

  if (status === 'signedIn') {
    const page = pageAt(window.location.pathname);
    return (
      <>
        {page ? (
          <>
            {page}
            <GlobalSearch personPath={personPagePath} />
          </>
        ) : <App onSignOut={signOut} />}
        <FaceScanStatus isFloating />
      </>
    );
  }

  return (
    <div className="family-picker">
      <form className="family-picker-card person-action-form login-form" onSubmit={signIn}>
        <h2>Sign in</h2>
        <p>Use your admin email and password.</p>
        <label>
          Email
          <input type="email" autoComplete="username" value={email} onChange={(event) => setEmail(event.target.value)} required autoFocus />
        </label>
        <label>
          Password
          <input type="password" autoComplete="current-password" value={password} onChange={(event) => setPassword(event.target.value)} required />
        </label>
        {error && <p className="person-action-error">{error}</p>}
        <button type="submit" className="family-picker-import" disabled={isSigningIn}>
          {isSigningIn ? 'Signing in...' : 'Sign in'}
        </button>
      </form>
    </div>
  );
}

export default LoginGate;
