import { ArrowUp } from 'lucide-react';
import { useTranslation } from 'react-i18next';
import { ContactCard } from './components/ContactCard';
import { Contents } from './components/Contents';
import { Hero } from './components/Hero';
import { PolicySectionView } from './components/PolicySectionView';
import { Summary } from './components/Summary';
import { TopBar } from './components/TopBar';
import { sections } from './policy';
import { ScrollSpyProvider } from './scroll-spy';

const spyOrder = ['summary', ...sections.map(({ id }) => id), 'contact'];

export function App() {
  const { t, i18n } = useTranslation();
  return (
    <ScrollSpyProvider order={spyOrder}>
      <TopBar />
      <main id="top" className="page" lang={i18n.resolvedLanguage}>
        <Hero />
        <div className="layout">
          <aside className="layout__aside">
            <Contents />
          </aside>
          <div className="layout__content">
            <Summary />
            {sections.map((section) => (
              <PolicySectionView key={section.id} section={section} />
            ))}
            <ContactCard />
          </div>
        </div>
      </main>
      <footer className="footer">
        <span>© MDocuments</span>
        <a className="footer__top" href="#top">
          <ArrowUp size={16} aria-hidden />
          {t('backToTop')}
        </a>
      </footer>
    </ScrollSpyProvider>
  );
}
