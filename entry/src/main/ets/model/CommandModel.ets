/**
 * 命令详情数据：标题、摘要和去除标题/摘要后的 Markdown 正文。
 * 正文由 @luvi/lv-markdown-in 在视图层解析渲染。
 */
export class CommandInfo {
  name: string;
  description: string;
  markdown: string;

  constructor(name: string, description: string, markdown: string) {
    this.name = name;
    this.description = description;
    this.markdown = markdown;
  }
}

export interface CommandIndexData {
  commands: string[];
}
