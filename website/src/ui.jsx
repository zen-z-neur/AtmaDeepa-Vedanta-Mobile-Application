import React, { useEffect, useRef } from 'react';
import { X, ArrowUpRight, ArrowRight, BookOpen, LoaderCircle } from 'lucide-react';
import { CATEGORIES } from './data';

export function Modal({ title, children, onClose, wide = false }) {
  const ref = useRef(); const closeRef = useRef(onClose); closeRef.current = onClose;
  useEffect(() => {
    const previous = document.activeElement; const old = document.body.style.overflow; document.body.style.overflow = 'hidden';
    ref.current?.querySelector('input,button,textarea,select')?.focus();
    const key = e => {
      if (e.key === 'Escape') closeRef.current?.();
      if (e.key === 'Tab') {
        const items = [...ref.current.querySelectorAll('button:not(:disabled),a,input,textarea,select,[tabindex="0"]')].filter(el => el.getClientRects().length);
        const first = items[0], last = items.at(-1);
        if (e.shiftKey && document.activeElement === first) { e.preventDefault(); last?.focus(); }
        if (!e.shiftKey && document.activeElement === last) { e.preventDefault(); first?.focus(); }
      }
    };
    document.addEventListener('keydown', key);
    return () => { document.body.style.overflow = old; document.removeEventListener('keydown', key); previous?.focus(); };
  }, []);
  return <div className="modal-backdrop" onMouseDown={e => e.target === e.currentTarget && onClose?.()}><section ref={ref} className={`modal ${wide ? 'modal-wide' : ''}`} role="dialog" aria-modal="true" aria-labelledby="modal-heading"><div className="modal-heading"><h2 id="modal-heading">{title}</h2><button className="icon-button" aria-label="Close dialog" onClick={onClose}><X size={20} /></button></div>{children}</section></div>;
}
export function Busy({ label = 'Opening a quiet space…' }) { return <div className="busy" role="status"><LoaderCircle className="spin" size={25} /><span>{label}</span></div>; }
export function Empty({ icon: Icon = BookOpen, title, children, action }) { return <div className="empty"><div className="empty-icon"><Icon size={28} strokeWidth={1.3} /></div><h3>{title}</h3><p>{children}</p>{action}</div>; }
export function PageHeading({ eyebrow, title, children, action }) { return <div className="page-heading"><div>{eyebrow && <span className="eyebrow">{eyebrow}</span>}<h1>{title}</h1>{children && <p>{children}</p>}</div>{action}</div>; }
export function SectionHeading({ title, subtitle, action, onClick }) { return <div className="section-heading"><div><h2>{title}</h2>{subtitle && <p>{subtitle}</p>}</div>{action && <button className="text-button" onClick={onClick}>{action}<ArrowRight size={16} /></button>}</div>; }
export function coverUrl(book) {
  const path = book?.coverAssetPath;
  return typeof path === 'string' && /^\/?assets\/covers\/[\w.-]+\.(png|jpe?g|webp)$/i.test(path) ? `/${path.replace(/^\//, '')}` : `/assets/covers/${book?.id || 'cover_default'}.png`;
}
export function BookCard({ book, onClick, count }) {
  const chapters = count ?? book.totalChapters ?? 1;
  return <button className="book-card" onClick={onClick}><div className={`book-cover category-${book.category}`}><img src={coverUrl(book)} alt="" loading="lazy" onError={e => { e.currentTarget.src = '/assets/covers/cover_default.png'; e.currentTarget.onerror = null; }} /><span className="book-spine" /><span className="book-open"><ArrowUpRight size={20} /></span></div><span className="book-meta">{CATEGORIES[book.category]}</span><h3>{book.titleEnglish}</h3><p>{chapters} {chapters === 1 ? 'chapter' : 'chapters'} <span>·</span> {book.titleSanskrit}</p></button>;
}
export function LampArt() { return <svg className="lamp-art" viewBox="0 0 460 370" aria-hidden="true"><defs><radialGradient id="halo"><stop stopColor="#dfb967" stopOpacity=".28" /><stop offset="1" stopColor="#dfb967" stopOpacity="0" /></radialGradient><linearGradient id="flame" x1="0" y1="1" x2="1" y2="0"><stop stopColor="#af5739"/><stop offset="1" stopColor="#e4c88e"/></linearGradient></defs><circle cx="230" cy="159" r="157" fill="url(#halo)"/><g fill="none" stroke="currentColor" strokeWidth=".65" opacity=".55"><circle cx="230" cy="159" r="131"/><circle cx="230" cy="159" r="112" strokeDasharray="2 7"/><circle cx="230" cy="159" r="151" strokeDasharray="1 10"/>{Array.from({ length: 16 }, (_, i) => <path key={i} d="M230 19 Q260 51 230 71 Q200 51 230 19Z" transform={`rotate(${i * 22.5} 230 159)`} />)}<path d="M80 287Q230 250 380 287M100 303Q230 273 360 303M126 319Q230 298 334 319"/><path d="M130 226Q230 315 330 226Q230 255 130 226Z" strokeWidth="1.5" fill="var(--hero-fill)"/><path d="M136 228Q230 253 324 228M155 245Q230 279 305 245M229 264V285M202 289Q230 279 258 289" strokeWidth="1.3"/></g><path d="M228 229C177 194 239 147 226 107C285 170 273 213 228 229Z" fill="url(#flame)" opacity=".9"/><path d="M231 229C206 209 235 188 233 165C255 196 252 216 231 229Z" fill="#f4ead2"/><path d="M231 226Q235 217 238 214" stroke="#695340" fill="none" strokeWidth="2"/><g fill="currentColor" opacity=".7"><path d="M68 115l3-7 3 7 7 3-7 3-3 7-3-7-7-3Z"/><path d="M382 199l2-5 2 5 5 2-5 2-2 5-2-5-5-2Z"/><circle cx="353" cy="76" r="2"/><circle cx="111" cy="207" r="1.7"/></g></svg>; }
