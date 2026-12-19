import { common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { Markdown, MarkdownController } from '@luvi/lv-markdown-in';

import { showToast } from '../utils/Toast';

/**
 * 基于 @luvi/lv-markdown-in 的原生 Markdown 渲染封装。
 * 负责配置与现有界面一致的样式、代码/选区复制、链接跳转拦截。
 */
@Component
export struct MarkdownRenderer {
  @Prop markdown: string = '';
  private controller: MarkdownController = new MarkdownController();

  aboutToAppear(): void {
    this.controller
      .setTitleColor('#1F2937')
      .setTitleSize([24, 20, 18, 16, 16, 16])
      .setTitleFontWeight(FontWeight.Bold)
      .setTextColor('#374151')
      .setTextSize(15)
      .setTextLineHeight(23)
      .setInlineCodeColor('#BE185D')
      .setInlineCodeBackgroundColor('#F3F4F6')
      .setInlineCodeBackgroundRadius(4)
      .setQuoteTextColor('#4B5563')
      .setQuoteBorderColor('#60A5FA')
      .setQuoteBorderWidth(3)
      .setQuoteBackgroundColor('#EFF6FF')
      .setQuoteBorderRadius(6)
      .setQuotePadding(12)
      .setCodeBlockTheme('light')
      .setCodeBlockBorderRadius(10)
      .setHyperlinkTextColor('#2563EB')
      .setHyperlinkUnderlineState(true)
      .setLazyRender(true)
      .setTextSelectionEnable(true)
      .setCodeCopyListener((text: string): void => {
        this.copyText(text, '已复制代码');
      })
      .setTextSelectionCopyListener((text: string): void => {
        this.copyText(text, '已复制');
      })
      .setHyperlinkClickListener((title: string, src: string): boolean => {
        return this.openLink(src);
      });
    this.controller.setBlockSpacing(12);
  }

  private openLink(src: string): boolean {
    if (!src.startsWith('http://') && !src.startsWith('https://')) {
      return true;
    }
    let hostContext: Object | undefined = this.getUIContext().getHostContext();
    if (hostContext === undefined) {
      return true;
    }
    (hostContext as common.UIAbilityContext).openLink(src).catch(() => {
      // 链接无法打开时静默忽略，文档阅读不受影响
    });
    return true;
  }

  /**
   * 将代码块或选中文本写入系统剪贴板并给出 Toast 反馈。
   */
  private copyText(content: string, successMessage: string): void {
    if (content.length === 0) {
      return;
    }
    let data: pasteboard.PasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, content);
    let uiContext: UIContext = this.getUIContext();
    pasteboard.getSystemPasteboard().setData(data).then((): void => {
      showToast(uiContext, successMessage);
    }).catch((error: Error): void => {
      showToast(uiContext, '复制失败');
    });
  }

  build() {
    Column() {
      Markdown({
        controller: this.controller,
        text: this.markdown,
        mode: 'text'
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
