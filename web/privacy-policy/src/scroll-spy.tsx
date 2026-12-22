import { createContext, type ReactNode, useCallback, useContext, useMemo, useState } from 'react';
import { useInView } from 'react-intersection-observer';

interface ScrollSpy {
  readonly activeId: string | null;
  readonly report: (id: string, visible: boolean) => void;
}

const ScrollSpyContext = createContext<ScrollSpy>({ activeId: null, report: () => undefined });

interface ScrollSpyProviderProps {
  readonly order: readonly string[];
  readonly children: ReactNode;
}

export function ScrollSpyProvider({ order, children }: ScrollSpyProviderProps) {
  const [visible, setVisible] = useState<ReadonlySet<string>>(new Set());

  const report = useCallback((id: string, isVisible: boolean) => {
    setVisible((current) => {
      if (current.has(id) === isVisible) return current;
      const next = new Set(current);
      if (isVisible) next.add(id);
      else next.delete(id);
      return next;
    });
  }, []);

  const value = useMemo(
    () => ({ activeId: order.find((id) => visible.has(id)) ?? order[0] ?? null, report }),
    [order, visible, report],
  );

  return <ScrollSpyContext.Provider value={value}>{children}</ScrollSpyContext.Provider>;
}

export function useActiveSection(): string | null {
  return useContext(ScrollSpyContext).activeId;
}

export function useSpiedSection(id: string) {
  const { report } = useContext(ScrollSpyContext);
  const { ref } = useInView({
    rootMargin: '-96px 0px -55% 0px',
    onChange: (inView) => report(id, inView),
  });
  return ref;
}
