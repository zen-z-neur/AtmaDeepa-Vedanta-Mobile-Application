import React from 'react';
import { createRoot } from 'react-dom/client';
import App from './App';
import './styles.css';

class ErrorBoundary extends React.Component {
  state = { error: null };
  static getDerivedStateFromError(error) { return { error }; }
  render() { return this.state.error ? <main className="fatal"><span className="eyebrow">ATMADEEPA</span><h1>A moment to begin again.</h1><p>Something interrupted this page. Your saved reading stays on this device.</p><button className="primary" onClick={() => location.reload()}>Reload the page</button></main> : this.props.children; }
}
createRoot(document.getElementById('root')).render(<ErrorBoundary><App /></ErrorBoundary>);
