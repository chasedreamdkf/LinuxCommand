import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';

import { COMMAND_FILE_DIR, COMMAND_INDEX_PATH } from '../common/Constants';
import { CommandIndexData, CommandInfo } from './CommandModel';

/**
 * 命令数据仓库，统一负责 rawfile 资源读取、文档元信息提取和内存缓存。
 */
export class CommandRepository {
  private context: common.UIAbilityContext;
  private commandList: string[] = [];
  private commandCache: Map<string, CommandInfo> = new Map<string, CommandInfo>();
  private allTexts: Map<string, string> = new Map<string, string>();
  private textDecoder: util.TextDecoder = util.TextDecoder.create('utf-8', { ignoreBOM: true });

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async loadCommandList(): Promise<string[]> {
    if (this.commandList.length > 0) {
      return this.commandList.slice();
    }

    let indexText: string | null = await this.readRawText(COMMAND_INDEX_PATH);
    if (indexText === null) {
      this.commandList = [];
      return [];
    }

    try {
      let indexData: CommandIndexData = JSON.parse(indexText) as CommandIndexData;
      this.commandList = indexData.commands.slice().sort();
    } catch (error) {
      this.commandList = [];
    }
    return this.commandList.slice();
  }

  /**
   * 加载全部命令文档的原始 Markdown（用于全文搜索索引），结果缓存。
   */
  async loadAllCommandTexts(): Promise<Map<string, string>> {
    if (this.allTexts.size > 0) {
      return this.allTexts;
    }
    let names: string[] = await this.loadCommandList();
    let texts: Map<string, string> = new Map<string, string>();
    for (let i = 0; i < names.length; i++) {
      let name: string = names[i];
      let content: string | null = await this.readRawText(`${COMMAND_FILE_DIR}/${name}.md`);
      if (content !== null) {
        texts.set(name, content);
      }
    }
    this.allTexts = texts;
    return this.allTexts;
  }

  async loadCommand(commandName: string): Promise<CommandInfo | null> {
    if (commandName.trim().length === 0) {
      return null;
    }
    if (this.commandCache.has(commandName)) {
      return this.commandCache.get(commandName)!;
    }

    try {
      let markdown: string | null = await this.readRawText(`${COMMAND_FILE_DIR}/${commandName}.md`);
      if (markdown === null) {
        return null;
      }
      let command: CommandInfo = this.parseCommandInfo(markdown, commandName);
      this.commandCache.set(commandName, command);
      return command;
    } catch (error) {
      return null;
    }
  }

  /**
   * 提取命令标题与摘要（语料主要为 Setext 标题 "name\n==="，兼容 "# name"），
   * 其余内容作为 Markdown 正文交给渲染库。
   */
  private parseCommandInfo(markdown: string, fallbackName: string): CommandInfo {
    let normalized: string = markdown.replace(/\r\n/g, '\n');
    let lines: string[] = normalized.split('\n');
    let name: string = fallbackName;
    let bodyStart: number = 0;

    if (lines.length > 0 && lines[0].trim().startsWith('# ')) {
      name = lines[0].trim().substring(2).trim();
      bodyStart = 1;
    } else if (lines.length > 1 && /^=+$/.test(lines[1].trim())) {
      if (lines[0].trim().length > 0) {
        name = lines[0].trim();
      }
      bodyStart = 2;
    }

    let descIndex: number = bodyStart;
    while (descIndex < lines.length && lines[descIndex].trim().length === 0) {
      descIndex += 1;
    }

    let description: string = '';
    if (descIndex < lines.length && !this.isBlockStart(lines[descIndex].trim())) {
      description = this.toPlainText(lines[descIndex].trim());
      let next: number = descIndex + 1;
      while (next < lines.length && lines[next].trim().length === 0) {
        next += 1;
      }
      bodyStart = next;
    } else {
      bodyStart = descIndex;
    }

    let body: string = lines.slice(bodyStart).join('\n').trim();
    return new CommandInfo(name, description, body);
  }

  private isBlockStart(line: string): boolean {
    return line.startsWith('#') || line.startsWith('```') || line.startsWith('|') ||
      line.startsWith('>') || line.startsWith('- ') || line.startsWith('* ') ||
      line.startsWith('+ ') || this.isOrderedListLine(line);
  }

  private isOrderedListLine(line: string): boolean {
    let dotIndex: number = line.indexOf('.');
    if (dotIndex <= 0 || dotIndex + 1 >= line.length || line.charAt(dotIndex + 1) !== ' ') {
      return false;
    }
    for (let i = 0; i < dotIndex; i++) {
      let char: string = line.charAt(i);
      if (char < '0' || char > '9') {
        return false;
      }
    }
    return true;
  }

  private toPlainText(content: string): string {
    let text: string = content;
    text = text.replace(/\[([^\]]+)\]\([^)]*\)/g, '$1');
    text = text.replace(/`([^`]*)`/g, '$1');
    text = text.replace(/\*\*([^*]+)\*\*/g, '$1');
    text = text.replace(/__([^_]+)__/g, '$1');
    return text.trim();
  }

  private async readRawText(rawFilePath: string): Promise<string | null> {
    try {
      let rawContent: Uint8Array = await this.context.resourceManager.getRawFileContent(rawFilePath);
      return this.textDecoder.decodeToString(rawContent);
    } catch (error) {
      return null;
    }
  }
}
