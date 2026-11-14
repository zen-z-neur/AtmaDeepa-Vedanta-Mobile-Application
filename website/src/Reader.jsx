import React, { useState } from 'react';
import { ArrowLeft, ArrowRight, Bookmark, Check, Copy, Headphones, Minus, Plus, Settings2, Share2, Volume2, X } from 'lucide-react';
import { Empty } from './ui';

export default function Reader({ verse, catalog, privateData, updatePrivate, language, navigate, notify }) {
  const [section, setSection] = useState('meaning'); const [options, setOptions] = useState(false);
  const [speaking, setSpeaking] = useState(false);
  if (!verse) return <Empty title="This verse is not in this edition." action={<button className="primary" onClick={() => navigate('/scriptures')}>Explore scriptures</button>}>Choose a scripture to continue reading.</Empty>;
  const book = catalog.scriptures.find(s => s.id === verse.scriptureId);
  const chapter = catalog.chapters.find(c => c.scriptureId === verse.scriptureId && c.chapterNumber === verse.chapterNumber);
  const siblings = catalog.verses.filter(v => v.scriptureId === verse.scriptureId).sort((a, b) => a.chapterNumber - b.chapterNumber || a.verseNumber - b.verseNumber);
  const index = siblings.findIndex(v => v.id === verse.id);
  const saved = privateData.bookmarks.includes(verse.id);
  const size = privateData.settings.webSanskritSize || 28;
  const translation = language === 'en' ? null : verse.translations?.[language];
  const tabs = [['meaning', 'Translation'], ['commentary', 'Commentary'], ['words', 'Word by word'], ['contemplation', 'Contemplate']];
  const change = next => { window.speechSynthesis?.cancel(); setSpeaking(false); navigate(`/read/${next.id}`); window.scrollTo({ top: 0, behavior: 'instant' }); };
  const toggleSaved = () => { updatePrivate({ ...privateData, bookmarks: saved ? privateData.bookmarks.filter(id => id !== verse.id) : [...privateData.bookmarks, verse.id] }); notify(saved ? 'Verse removed from saved' : 'Verse saved to your collection'); };
  const speak = () => {
    if (speaking) { speechSynthesis.cancel(); setSpeaking(false); return; }
    if (!window.speechSynthesis) return notify('Speech is unavailable in this browser.');
    const u = new SpeechSynthesisUtterance(verse.sanskritVerse); u.lang = 'hi-IN'; u.rate = .72; u.onend = () => setSpeaking(false); u.onerror = () => { setSpeaking(false); notify('Speech could not play. Check your browser voices.'); }; speechSynthesis.speak(u); setSpeaking(true);
  };
  return <div className="reader-page" key={verse.id}>
    <div className="reader-top"><button className="text-button" onClick={() => navigate(`/book/${verse.scriptureId}`)}><ArrowLeft size={16} />{book?.titleEnglish || verse.scriptureId}</button><span>Chapter {verse.chapterNumber} <span className="dot">/</span> Verse {verse.verseNumber}</span><button className="icon-button" aria-label="Reading preferences" onClick={() => setOptions(!options)}><Settings2 size={19} /></button></div>
    {options && <div className="reading-options"><span>Sanskrit text size</span><div className="segmented"><button aria-label="Decrease Sanskrit size" disabled={size <= 20} onClick={() => updatePrivate({ ...privateData, settings: { ...privateData.settings, webSanskritSize: size - 2 } })}><Minus size={15}/></button><span>{size}</span><button aria-label="Increase Sanskrit size" disabled={size >= 44} onClick={() => updatePrivate({ ...privateData, settings: { ...privateData.settings, webSanskritSize: size + 2 } })}><Plus size={15}/></button></div><button className="icon-button" onClick={() => setOptions(false)} aria-label="Close reading preferences"><X size={16}/></button></div>}
    <div className="reader-title"><span className="eyebrow">{book?.titleEnglish}</span><h1>{chapter?.titleEnglish || `Chapter ${verse.chapterNumber}`}</h1><p className="devanagari">{chapter?.titleSanskrit}</p></div>
    <article className="verse-original"><span className="verse-number">{String(verse.chapterNumber).padStart(2, '0')} <span>·</span> {String(verse.verseNumber).padStart(2, '0')}</span><p className="sanskrit" style={{ fontSize: `${size}px` }} lang="sa">{verse.sanskritVerse}</p>{privateData.settings.webShowTransliteration !== false && verse.transliteration && <p className="transliteration">{verse.transliteration}</p>}<div className="verse-actions"><button onClick={toggleSaved} className={saved ? 'active' : ''} aria-label={saved ? 'Unsave verse' : 'Save verse'}><Bookmark size={17} fill={saved ? 'currentColor' : 'none'}/><span>{saved ? 'Saved' : 'Save verse'}</span></button><button onClick={async () => { try { await navigator.clipboard.writeText(`${verse.sanskritVerse}\n\n${verse.asItIsMeaning || ''}\n— ${book?.titleEnglish}, ${verse.chapterNumber}.${verse.verseNumber}`); notify('Verse copied'); } catch { notify('Copy is unavailable in this browser.'); } }}><Copy size={17}/><span>Copy</span></button><button onClick={async () => { try { const url = location.href; if (navigator.share) await navigator.share({ title: book?.titleEnglish, text: verse.sanskritVerse, url }); else { await navigator.clipboard.writeText(url); notify('Reading link copied'); } } catch (e) { if (e.name !== 'AbortError') notify('Unable to share this verse.'); } }}><Share2 size={17}/><span>Share</span></button><button onClick={speak}><Volume2 size={17}/><span>{speaking ? 'Stop speech' : 'Read aloud'}</span></button></div></article>
    {verse.audioAssetUrl && /^https:\/\//.test(verse.audioAssetUrl) && <div className="verse-audio"><Headphones size={20}/><audio controls preload="none" src={verse.audioAssetUrl}>Your browser does not support audio.</audio></div>}
    <div className="reader-tabs" role="tablist" aria-label="Study sections">{tabs.map(([key, name]) => <button key={key} role="tab" aria-selected={section === key} onClick={() => setSection(key)}>{name}</button>)}</div>
    {language !== 'en' && !translation && <p className="inline-note">A reviewed translation is not available in this language. English is shown.</p>}
    <div className="reading-content" role="tabpanel" tabIndex="0">
      {section === 'meaning' && <><span className="eyebrow">THE MEANING</span><p className="translation-text">{translation?.meaning || verse.asItIsMeaning || 'A translation has not been added to this verse yet.'}</p>{(translation?.anvaya || verse.anvaya) && <div className="anvaya"><h3>Anvaya · Natural word order</h3><p className="devanagari" lang="sa">{translation?.anvaya || verse.anvaya}</p></div>}</>}
      {section === 'commentary' && <><span className="eyebrow">A DEEPER UNDERSTANDING</span><p>{translation?.commentary || verse.vedanticExplanation || 'Commentary for this verse is still being prepared.'}</p>{verse.keyConcepts?.length > 0 && <div className="tags">{verse.keyConcepts.map(k => <span key={k}>{k}</span>)}</div>}</>}
      {section === 'words' && <><span className="eyebrow">ONE WORD AT A TIME</span>{(translation?.words || verse.wordBreakdown || []).length ? <div className="word-grid">{(translation?.words || verse.wordBreakdown).map((w, i) => <div className="word" key={i}><h3 lang="sa">{w.sanskritWord}</h3><i>{w.transliteration}</i><p>{w.directMeaning}</p><small>{w.grammaticalRole}</small></div>)}</div> : <p>Word meanings have not been added yet.</p>}</>}
      {section === 'contemplation' && <div className="contemplation"><span className="eyebrow">LET THE WORDS SETTLE</span><h2>{translation?.contemplation || verse.contemplationQuestion || 'What does this verse invite you to notice in your own experience?'}</h2><p>Pause for a moment. You do not need to arrive at an answer.</p><button className="secondary" onClick={() => navigate('/practice')}>Open my reflection journal <ArrowRight size={16}/></button></div>}
    </div>
    <div className="reader-pagination"><button className="secondary" disabled={index <= 0} onClick={() => change(siblings[index - 1])}><ArrowLeft size={16}/>Previous verse</button><span>{index + 1} of {siblings.length}</span><button className="primary" disabled={index === siblings.length - 1} onClick={() => change(siblings[index + 1])}>Next verse<ArrowRight size={16}/></button></div>
  </div>;
}
