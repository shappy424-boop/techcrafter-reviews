/**
 * useStorageUpload — Centralized file-to-URL conversion for image uploads.
 *
 * Converts a browser File to a base64 data URL that can be stored as a
 * string in the backend (avatarUrl, imageUrl fields). This approach is
 * compatible with the current backend types which use `string` for image fields.
 */
import { useState } from "react";

export interface UploadResult {
  url: string;
  dataUrl: string;
}

export interface UseStorageUploadOptions {
  maxSizeBytes?: number;
  accept?: string;
}

export function useStorageUpload(options: UseStorageUploadOptions = {}) {
  const { maxSizeBytes = 2_000_000 } = options;
  const [isUploading, setIsUploading] = useState(false);
  const [uploadProgress, setUploadProgress] = useState(0);

  const upload = async (file: File): Promise<UploadResult> => {
    if (file.size > maxSizeBytes) {
      throw new Error(
        `File exceeds maximum size of ${Math.round(maxSizeBytes / 1_000_000)}MB.`,
      );
    }

    setIsUploading(true);
    setUploadProgress(0);

    return new Promise<UploadResult>((resolve, reject) => {
      const reader = new FileReader();
      reader.onloadstart = () => setUploadProgress(10);
      reader.onprogress = (e) => {
        if (e.lengthComputable) {
          setUploadProgress(Math.round((e.loaded / e.total) * 90));
        }
      };
      reader.onload = () => {
        setUploadProgress(100);
        setIsUploading(false);
        const dataUrl = reader.result as string;
        resolve({ url: dataUrl, dataUrl });
      };
      reader.onerror = () => {
        setIsUploading(false);
        reject(new Error("Failed to read file."));
      };
      reader.readAsDataURL(file);
    });
  };

  const reset = () => {
    setIsUploading(false);
    setUploadProgress(0);
  };

  return { upload, isUploading, uploadProgress, reset };
}
